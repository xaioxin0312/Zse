import Foundation
import CommonCrypto

public enum WatchCipher {
    public static let zeroIV = Data(repeating: 0, count: kCCBlockSizeAES128)

    public static func aes256CBCEncryptHex(plain: String, base64Key: String) throws -> String {
        let key = try key32(from: base64Key)
        let encrypted = try crypt(data: Data(plain.utf8), key: key, operation: CCOperation(kCCEncrypt))
        return WatchPy.hexEncodeUpper(encrypted)
    }

    public static func aes256CBCDecryptHex(cipherHex: String, base64Key: String) throws -> String {
        let key = try key32(from: base64Key)
        let cipher = try WatchPy.hexDecode(cipherHex)
        let decrypted = try crypt(data: cipher, key: key, operation: CCOperation(kCCDecrypt))
        return String(decoding: decrypted, as: UTF8.self)
    }

    public static func hmacSHA256Hex(message: String, key: String) -> String {
        let keyData = Data(key.utf8)
        let messageData = Data(message.utf8)
        var digest = [UInt8](repeating: 0, count: Int(CC_SHA256_DIGEST_LENGTH))
        keyData.withUnsafeBytes { keyBuffer in
            messageData.withUnsafeBytes { messageBuffer in
                CCHmac(
                    CCHmacAlgorithm(kCCHmacAlgSHA256),
                    keyBuffer.baseAddress,
                    keyData.count,
                    messageBuffer.baseAddress,
                    messageData.count,
                    &digest
                )
            }
        }
        return digest.map { String(format: "%02X", $0) }.joined()
    }

    public static func buildWatchSign(parameters: [String: String], signKey: String) -> String {
        let canonical = parameters
            .filter { $0.key != "sign" }
            .sorted { $0.key < $1.key }
            .map { "\($0.key)=\($0.value)&" }
            .joined() + "password=\(signKey)"
        return hmacSHA256Hex(message: canonical, key: signKey)
    }

    static func key32(from base64Key: String) throws -> Data {
        let decoded = try WatchPy.base64Decode(base64Key)
        if decoded.count >= kCCKeySizeAES256 {
            return Data(decoded.prefix(kCCKeySizeAES256))
        }
        return decoded + Data(repeating: 0, count: kCCKeySizeAES256 - decoded.count)
    }

    private static func crypt(data: Data, key: Data, operation: CCOperation) throws -> Data {
        var output = Data(count: data.count + kCCBlockSizeAES128)
        let outputCapacity = output.count
        var outputLength = 0
        let status = output.withUnsafeMutableBytes { outputBuffer in
            data.withUnsafeBytes { dataBuffer in
                key.withUnsafeBytes { keyBuffer in
                    zeroIV.withUnsafeBytes { ivBuffer in
                        CCCrypt(
                            operation,
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(kCCOptionPKCS7Padding),
                            keyBuffer.baseAddress,
                            key.count,
                            ivBuffer.baseAddress,
                            dataBuffer.baseAddress,
                            data.count,
                            outputBuffer.baseAddress,
                            outputCapacity,
                            &outputLength
                        )
                    }
                }
            }
        }
        guard status == kCCSuccess else { throw WatchAPIError.invalidCiphertext }
        output.count = outputLength
        return output
    }
}
