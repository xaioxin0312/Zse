import Foundation

public enum WatchPy {
    public static func value(_ value: Any?) throws -> String {
        guard let value else { return "null" }
        if let string = value as? String { return quote(string) }
        if let bool = value as? Bool { return bool ? "true" : "false" }
        if let number = value as? NSNumber { return number.stringValue }
        if let object = value as? [String: Any] {
            let parts = try object.map { key, item in
                "\(quote(key)):\(try Self.value(item))"
            }
            return "{" + parts.joined(separator: ", ") + "}"
        }
        if let array = value as? [Any] {
            let parts = try array.map { try Self.value($0) }
            return "[" + parts.joined(separator: ", ") + "]"
        }
        if let encodable = value as? AnySendable {
            let data = try JSONEncoder().encode(encodable)
            return String(decoding: data, as: UTF8.self)
        }
        return quote(String(describing: value))
    }

    public static func scalarString(_ value: Any?) -> String {
        guard let value else { return "" }
        return String(describing: value)
    }

    public static func object(_ pairs: [(String, Any?)]) throws -> String {
        let fields = try pairs.map { key, value in
            "\(quote(key)):\(try self.value(value))"
        }
        return "{" + fields.joined(separator: ", ") + "}"
    }

    public static func quote(_ string: String) -> String {
        var result = "\""
        for scalar in string.unicodeScalars {
            switch scalar.value {
            case 0x22: result += "\\\""
            case 0x5C: result += "\\\\"
            case 0x08: result += "\\b"
            case 0x0C: result += "\\f"
            case 0x0A: result += "\\n"
            case 0x0D: result += "\\r"
            case 0x09: result += "\\t"
            case 0..<0x20: result += String(format: "\\u%04x", scalar.value)
            default: result.append(String(scalar))
            }
        }
        result += "\""
        return result
    }

    public static func base64Decode(_ value: String) throws -> Data {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        let padded = normalized + String(repeating: "=", count: (4 - normalized.count % 4) % 4)
        guard let data = Data(base64Encoded: padded, options: [.ignoreUnknownCharacters]) else {
            throw WatchAPIError.invalidEncryptionKey
        }
        return data
    }

    public static func base64EncodeNoWrap(_ data: Data) -> String {
        data.base64EncodedString(options: [.endLineWithLineFeed])
            .replacingOccurrences(of: "\n", with: "")
            .replacingOccurrences(of: "\r", with: "")
    }

    public static func hexEncodeUpper(_ data: Data) -> String {
        data.map { String(format: "%02X", $0) }.joined()
    }

    public static func hexDecode(_ value: String) throws -> Data {
        let normalized = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.count.isMultiple(of: 2) else { throw WatchAPIError.invalidCiphertext }
        var data = Data(capacity: normalized.count / 2)
        var index = normalized.startIndex
        while index < normalized.endIndex {
            let next = normalized.index(index, offsetBy: 2)
            guard let byte = UInt8(normalized[index..<next], radix: 16) else {
                throw WatchAPIError.invalidCiphertext
            }
            data.append(byte)
            index = next
        }
        return data
    }
}
