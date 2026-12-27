import Foundation
import XCTest
@testable import MergedGarage

final class WatchProtocolTests: XCTestCase {
    private struct Fixture: Decodable {
        struct AES: Decodable { let keyBase64: String; let plaintext: String; let cipherHexUpper: String }
        struct HMAC: Decodable { let keyHex: String; let message: String; let digestHexUpper: String }
        let aes256CbcZeroIvPkcs7: AES
        let hmacSha256: HMAC
    }

    private func fixture() throws -> Fixture {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "watch_crypto_vectors", withExtension: "json"))
        return try JSONDecoder().decode(Fixture.self, from: Data(contentsOf: url))
    }

    func testKey32ZeroPadsShortBase64Material() throws {
        let key = try WatchCipher.key32(from: "AQID")
        XCTAssertEqual(key.count, 32)
        XCTAssertEqual(Array(key.prefix(3)), [1, 2, 3])
        XCTAssertEqual(Array(key.dropFirst(3)), Array(repeating: 0, count: 29))
    }

    func testKey32TruncatesLongMaterialToFirst32Bytes() throws {
        let data = Data((0..<40).map(UInt8.init))
        let key = try WatchCipher.key32(from: data.base64EncodedString())
        XCTAssertEqual(key, Data((0..<32).map(UInt8.init)))
    }

    func testHMACSHA256KnownAnswer() throws {
        let f = try fixture().hmacSha256
        let keyData = try WatchPy.hexDecode(f.keyHex)
        let key = String(data: keyData, encoding: .isoLatin1) ?? ""
        XCTAssertEqual(WatchCipher.hmacSHA256Hex(message: f.message, key: key), f.digestHexUpper)
    }

    func testAES256CBCZeroIVKnownAnswerAndRoundTrip() throws {
        let f = try fixture().aes256CbcZeroIvPkcs7
        let cipher = try WatchCipher.aes256CBCEncryptHex(plain: f.plaintext, base64Key: f.keyBase64)
        XCTAssertEqual(cipher, f.cipherHexUpper)
        XCTAssertEqual(try WatchCipher.aes256CBCDecryptHex(cipherHex: f.cipherHexUpper, base64Key: f.keyBase64), f.plaintext)
    }

    func testBuildWatchSignSortsKeysAndExcludesSign() {
        let parameters = ["b": "2", "sign": "ignored", "a": "1"]
        let actual = WatchCipher.buildWatchSign(parameters: parameters, signKey: "k")
        let expected = WatchCipher.hmacSHA256Hex(message: "a=1&b=2&password=k", key: "k")
        XCTAssertEqual(actual, expected)
    }

    func testWatchPyObjectEscapesStringValues() throws {
        let actual = try WatchPy.object([("request", "line\n\"two\\")])
        XCTAssertEqual(actual, "{\"request\":\"line\\n\\\"two\\\\\"}")
    }

    func testEndpointTableContainsRecoveredRoutes() {
        XCTAssertEqual(WatchApiClient.endpoints.count, 12)
        XCTAssertEqual(WatchApiClient.endpoints["remoteControl"]?.path, "watch/control/rc/remoteControl")
        XCTAssertEqual(WatchApiClient.endpoints["vehicleRealTimeResult"]?.fields.count, 6)
    }
}
