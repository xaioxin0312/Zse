import Foundation

public final class WatchApiClient {
    public static let defaultBaseURL = URL(string: "https://dilinkwatchapp-cn.byd.auto/")!

    public static let endpoints: [String: WatchEndpoint] = [
        "createQrCode": .init(path: "watch/watchApp/login/watchLogin/createQrCode", fields: ["watchImei", "watchModel", "watchBrand", "watchName", "reqTimestamp", "watchAppVersion", "watchOs", "sign"]),
        "getToken": .init(path: "watch/watchApp/login/watchLogin/getToken", fields: ["uuid"]),
        "qrCodeStatus": .init(path: "watch/watchApp/login/watchLogin/getQRCodeStatus", fields: ["uuid", "appChannel"]),
        "serverTime": .init(path: "watch/watchApp/login/watchLogin/getServerCurrentTime", fields: []),
        "vehicleInfo": .init(path: "watch/watchApp/login/watchLogin/getVehicleInfo", fields: []),
        "watchBlueInfo": .init(path: "watch/discern/bluetooth/getWatchBlueInfo", fields: []),
        "vehicleRealTimeRequest": .init(path: "watch/vehicleInfo/vehicle/vehicleRealTimeRequest", fields: ["vin", "energyType", "version", "tboxVersion"]),
        "vehicleRealTimeResult": .init(path: "watch/vehicleInfo/vehicle/vehicleRealTimeResult", fields: ["vin", "energyType", "tboxVersion", "requestSerial", "version", "support"]),
        "statusNow": .init(path: "watch/control/rc/getStatusNow", fields: ["vin"]),
        "remoteAwake": .init(path: "watch/control/rc/remoteAwakeRequest", fields: ["vin"]),
        "remoteControl": .init(path: "watch/control/rc/remoteControl", fields: ["vin", "tboxVersion", "requestSerial", "autoType", "commandPwd", "commandType", "controlParamsMap", "version", "deviceType", "source"]),
        "remoteControlResultPlain": .init(path: "watch/control/rc/remoteControlResult", fields: ["vin", "tboxVersion", "requestSerial", "commandType", "version"])
    ]

    private let http: WatchHTTPClient
    private var session: WatchSession

    public init(session: WatchSession, baseURL: URL = WatchApiClient.defaultBaseURL, transport: any WatchTransportCipher = UnconfiguredWatchTransportCipher(), urlSession: URLSession = .shared) {
        self.session = session
        self.http = WatchHTTPClient(baseURL: baseURL, session: urlSession, transport: transport)
    }

    public func setSession(_ session: WatchSession) { self.session = session }

    public func vehicleRealTimeRequest(vin: String, energyType: String, version: String, tboxVersion: String) async throws -> WatchResponse {
        try await request(name: "vehicleRealTimeRequest", body: ["vin": vin, "energyType": energyType, "version": version, "tboxVersion": tboxVersion])
    }

    public func vehicleRealTimeResult(vin: String, energyType: String, tboxVersion: String, requestSerial: String, version: String, support: String) async throws -> WatchResponse {
        try await request(name: "vehicleRealTimeResult", body: ["vin": vin, "energyType": energyType, "tboxVersion": tboxVersion, "requestSerial": requestSerial, "version": version, "support": support])
    }

    public func statusNow(vin: String) async throws -> WatchResponse {
        try await request(name: "statusNow", body: ["vin": vin])
    }

    public func request(name: String, body: [String: Any]) async throws -> WatchResponse {
        guard let endpoint = Self.endpoints[name] else { throw WatchAPIError.invalidURL }
        let timestamp = String(Int(Date().timeIntervalSince1970 * 1000))
        var business = body
        business["watchImei"] = session.watchImei
        business["reqTimestamp"] = timestamp
        addSessionFields(to: &business)

        let plain = try WatchPy.value(business)
        let encryptionKey = session.encryToken
        guard let encryptionKey else { throw WatchAPIError.missingEncryptionKey }
        let signKey = session.signToken ?? encryptionKey
        let encrypted = try WatchCipher.aes256CBCEncryptHex(plain: plain, base64Key: encryptionKey)

        var signatureParams: [String: String] = [:]
        for (key, value) in business { signatureParams[key] = String(describing: value) }
        let sign = WatchCipher.buildWatchSign(parameters: signatureParams, signKey: signKey)
        let outer: [String: Any] = [
            "encryData": encrypted,
            "reqTimestamp": timestamp,
            "watchImei": session.watchImei,
            "sign": sign
        ]
        let bodyText = try WatchPy.value(outer)
        let responseData = try await http.post(path: endpoint.path, body: bodyText, envelope: .init(device: ["watchImei": session.watchImei], serviceTime: timestamp))
        return try decodeBusiness(responseData)
    }

    private func addSessionFields(to body: inout [String: Any]) {
        let fields: [(String, String?)] = [
            ("identifier", session.identifier), ("identifierType", session.identifierType),
            ("objective", session.objective), ("vehicleBrand", session.vehicleBrand),
            ("appChannel", session.appChannel)
        ]
        for (key, value) in fields where value != nil { body[key] = value }
    }

    private func decodeBusiness(_ data: Data) throws -> WatchResponse {
        guard let envelope = try? JSONDecoder().decode([String: AnySendable].self, from: data) else {
            throw WatchAPIError.invalidResponse
        }
        if case .string(let code)? = envelope["code"], code != "0", !code.isEmpty {
            let message = envelope["message"].flatMap(stringValue)
            throw WatchAPIError.apiCode(code, message)
        }
        let encryptedValue = envelope["respondData"] ?? envelope["response"]
        guard let encrypted = stringValue(encryptedValue) else {
            throw WatchAPIError.malformedEnvelope
        }
        guard let key = session.encryToken else { throw WatchAPIError.missingEncryptionKey }
        let plaintext = try WatchCipher.aes256CBCDecryptHex(cipherHex: encrypted, base64Key: key)
        guard let businessData = plaintext.data(using: .utf8),
              let business = try? JSONDecoder().decode([String: AnySendable].self, from: businessData) else {
            throw WatchAPIError.invalidResponse
        }
        return WatchResponse(envelope: envelope, business: business)
    }

    private func stringValue(_ value: AnySendable?) -> String? {
        guard let value else { return nil }
        if case .string(let text) = value { return text }
        return nil
    }
}
