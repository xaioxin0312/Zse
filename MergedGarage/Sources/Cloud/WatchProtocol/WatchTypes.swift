import Foundation

public enum WatchHTTPMethod: String {
    case post = "POST"
}

public struct WatchEndpoint: Sendable {
    public let path: String
    public let fields: [String]

    public init(path: String, fields: [String]) {
        self.path = path
        self.fields = fields
    }
}

public struct WatchSession: Codable, Sendable {
    public var watchImei: String
    public var watchModel: String
    public var watchBrand: String
    public var watchName: String
    public var signToken: String?
    public var encryToken: String?
    public var appChannel: String?
    public var identifier: String?
    public var identifierType: String?
    public var objective: String?
    public var vehicleBrand: String?
    public var appVersion: String?
    public var softType: String?
    public var terminalType: String?
    public var passWord: String?
    public var support: String?
    public var timeBaseMilliseconds: Int64?

    public init(watchImei: String, watchModel: String = "WATCH", watchBrand: String = "", watchName: String = "WATCH", signToken: String? = nil, encryToken: String? = nil) {
        self.watchImei = watchImei
        self.watchModel = watchModel
        self.watchBrand = watchBrand
        self.watchName = watchName
        self.signToken = signToken
        self.encryToken = encryToken
    }
}

public enum WatchAPIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case missingEncryptionKey
    case invalidEncryptionKey
    case invalidCiphertext
    case unsupportedTransport
    case malformedEnvelope
    case apiCode(String, String?)

    public var errorDescription: String? {
        switch self {
        case .invalidURL: return "迪联接口 URL 无效"
        case .invalidResponse: return "迪联接口响应格式无效"
        case .httpStatus(let code): return "迪联接口 HTTP 状态码：\(code)"
        case .missingEncryptionKey: return "缺少业务解密密钥"
        case .invalidEncryptionKey: return "业务解密密钥格式无效"
        case .invalidCiphertext: return "业务密文格式无效"
        case .unsupportedTransport: return "WBSK 传输层尚未绑定 native CryptoTool"
        case .malformedEnvelope: return "迪联响应 envelope 缺少可处理字段"
        case .apiCode(let code, let message): return "迪联业务错误 code=\(code) \(message ?? "")"
        }
    }
}

public struct WatchResponse: Sendable {
    public let envelope: [String: AnySendable]
    public let business: [String: AnySendable]

    public init(envelope: [String: AnySendable], business: [String: AnySendable]) {
        self.envelope = envelope
        self.business = business
    }
}

/// JSON-safe recursive value used by the protocol layer and diagnostic fixtures.
public enum AnySendable: Codable, Sendable, Equatable {
    case string(String)
    case number(Double)
    case bool(Bool)
    case object([String: AnySendable])
    case array([AnySendable])
    case null

    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null; return }
        if let value = try? container.decode(Bool.self) { self = .bool(value); return }
        if let value = try? container.decode(Double.self) { self = .number(value); return }
        if let value = try? container.decode(String.self) { self = .string(value); return }
        if let value = try? container.decode([String: AnySendable].self) { self = .object(value); return }
        if let value = try? container.decode([AnySendable].self) { self = .array(value); return }
        throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .bool(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }
}
