import Foundation

public final class WatchApiClient {
    public static let defaultBaseURL = URL(string: "https://dilinkwatchapp-cn.byd.auto/")!

    public static let endpoints: [String: WatchEndpoint] = [
        "createQrCode": .init(path: "watch/watchApp/login/watchLogin/createQrCode", fields: ["watchImei", "watchModel", "watchBrand", "watchName", "reqTimestamp", "watchAppVersion", "watchOs", "sign"]),
        "getToken": .init(path: "watch/watchApp/login/watchLogin/getToken", fields: ["uuid"]),
        "qrCodeStatus": .init(path: "watch/watchApp/login/watchLogin/getQRCodeStatus", fields: ["uuid"]),
        "serverTime": .init(path: "watch/watchApp/login/watchLogin/getServerCurrentTime", fields: ["watch information fields"]),
        "vehicleInfo": .init(path: "watch/watchApp/login/watchLogin/getVehicleInfo", fields: ["appVersion", "softType", "terminalType"]),
        "watchBlueInfo": .init(path: "watch/discern/bluetooth/getWatchBlueInfo", fields: ["appVersion", "softType", "terminalType"]),
        "vehicleRealTimeRequest": .init(path: "watch/vehicleInfo/vehicle/vehicleRealTimeRequest", fields: ["vin", "energyType", "version", "tboxVersion"]),
        "vehicleRealTimeResult": .init(path: "watch/vehicleInfo/vehicle/vehicleRealTimeResult", fields: ["vin", "energyType", "tboxVersion", "requestSerial", "version", "support"]),
        "statusNow": .init(path: "watch/control/rc/getStatusNow", fields: ["vin"]),
        "remoteAwake": .init(path: "watch/control/rc/remoteAwakeRequest", fields: ["vin"]),
        "remoteControl": .init(path: "watch/control/rc/remoteControl", fields: ["vin", "tboxVersion", "requestSerial", "autoType", "commandPwd", "commandType", "controlParamsMap", "version", "deviceType", "source"]),
        "remoteControlResultPlain": .init(path: "watch/control/rc/remoteControlResult", fields: ["vin", "tboxVersion", "requestSerial", "commandType", "version"])
    ]

    private let http: WatchHTTPClient
    private let transport: any WatchTransportCipher
    private var session: WatchSession

    public init(session: WatchSession, baseURL: URL = WatchApiClient.defaultBaseURL, transport: any WatchTransportCipher = UnconfiguredWatchTransportCipher(), urlSession: URLSession = .shared) {
        self.session = session
        self.transport = transport
        self.http = WatchHTTPClient(baseURL: baseURL, session: urlSession, transport: transport)
    }

    public func setSession(_ session: WatchSession) { self.session = session }
    public func currentSession() -> WatchSession { session }

    // Pre-session calls use watchImei for both body AES key and signature key, matching DEX call sites.
    public func createQrCode() async throws -> [String: AnySendable] {
        let body = watchInfoBody()
        let raw = try await post(path: Self.endpoints["createQrCode"]!.path, body: body)
        return try business(raw, encryptionKey: session.watchImei)
    }

    public func getToken(uuid: String) async throws -> [String: AnySendable] {
        let body = try bodyParams(fields: ["uuid": uuid], encryptionKey: session.watchImei, signKey: session.watchImei, includeSessionFields: false, includeChannel: true)
        let raw = try await post(path: Self.endpoints["getToken"]!.path, body: body)
        let result = try business(raw, encryptionKey: session.watchImei)
        updateSession(from: result)
        return result
    }

    public func qrCodeStatus(uuid: String) async throws -> [String: AnySendable] {
        let body = try bodyParams(fields: ["uuid": uuid], encryptionKey: session.watchImei, signKey: session.watchImei, includeSessionFields: false, includeChannel: false)
        let raw = try await post(path: Self.endpoints["qrCodeStatus"]!.path, body: body)
        let result = try business(raw, encryptionKey: session.watchImei)
        if let channel = result["appChannel"]?.stringValue, !channel.isEmpty { session.appChannel = channel }
        return result
    }

    public func serverTime() async throws -> [String: AnySendable] {
        let raw = try await post(path: Self.endpoints["serverTime"]!.path, body: watchInfoBody(extra: ["objective": "", "identifier": ""]))
        let result = try business(raw, encryptionKey: session.watchImei)
        if let server = Int64(result["serverTime"]?.stringValue ?? "0"), server != 0 {
            let span = Int64(result["timeSpan"]?.stringValue ?? "0") ?? 0
            let offset = server - Int64(Date().timeIntervalSince1970 * 1000)
            if abs(offset) <= span { session.timeBaseMilliseconds = offset }
        }
        return result
    }

    public func vehicleInfo() async throws -> [String: AnySendable] {
        try await sessionRequest(name: "vehicleInfo", fields: [:])
    }

    public func watchBlueInfo() async throws -> [String: AnySendable] {
        try await sessionRequest(name: "watchBlueInfo", fields: [:])
    }

    public func vehicleRealTimeRequest(vin: String, energyType: String, version: String, tboxVersion: String) async throws -> [String: AnySendable] {
        try await sessionRequest(name: "vehicleRealTimeRequest", fields: ["vin": vin, "energyType": energyType, "version": version, "tboxVersion": tboxVersion])
    }

    public func vehicleRealTimeResult(vin: String, energyType: String, tboxVersion: String, requestSerial: String, version: String, support: String) async throws -> [String: AnySendable] {
        try await sessionRequest(name: "vehicleRealTimeResult", fields: ["vin": vin, "energyType": energyType, "tboxVersion": tboxVersion, "requestSerial": requestSerial, "version": version, "support": support])
    }

    public func statusNow(vin: String) async throws -> [String: AnySendable] {
        try await sessionRequest(name: "statusNow", fields: ["vin": vin])
    }

    public func remoteAwake(vin: String) async throws -> [String: AnySendable] {
        try await sessionRequest(name: "remoteAwake", fields: ["vin": vin])
    }

    public func remoteControl(vin: String, tboxVersion: String, requestSerial: String, autoType: String, commandPwd: String, commandType: String, controlParamsMap: String, version: String, deviceType: String) async throws -> [String: AnySendable] {
        try await sessionRequest(name: "remoteControl", fields: [
            "vin": vin, "tboxVersion": tboxVersion, "requestSerial": requestSerial,
            "autoType": autoType, "commandPwd": commandPwd, "commandType": commandType,
            "controlParamsMap": controlParamsMap, "version": version, "deviceType": deviceType,
            "source": "watch"
        ])
    }

    public func remoteControlResultPlain(vin: String, tboxVersion: String, requestSerial: String, commandType: String, version: String) async throws -> String {
        let fields: [String: Any] = ["vin": vin, "tboxVersion": tboxVersion, "requestSerial": requestSerial, "commandType": commandType, "version": version, "source": "watch", "deviceType": "0"]
        let body = try sessionBody(fields: fields)
        let raw = try await post(path: Self.endpoints["remoteControlResultPlain"]!.path, body: body)
        let envelope = try unwrapTransport(raw)
        guard let encrypted = firstString(envelope, keys: ["respondData", "response"]) else { return "" }
        guard let key = session.encryToken else { throw WatchAPIError.missingEncryptionKey }
        return try WatchCipher.aes256CBCDecryptHex(cipherHex: encrypted, base64Key: key)
    }

    public func sessionRequest(name: String, fields: [String: Any]) async throws -> [String: AnySendable] {
        guard let endpoint = Self.endpoints[name] else { throw WatchAPIError.invalidURL }
        var params = fields
        if name == "vehicleInfo" || name == "watchBlueInfo" {
            params["appVersion"] = session.appVersion ?? ""
            params["softType"] = session.softType ?? ""
            if let terminalType = session.terminalType, !terminalType.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                params["terminalType"] = terminalType
            }
        }
        let raw = try await post(path: endpoint.path, body: sessionBody(fields: params))
        guard let key = session.encryToken else { throw WatchAPIError.missingEncryptionKey }
        return try business(raw, encryptionKey: key)
    }

    private func sessionBody(fields: [String: Any]) throws -> String {
        let key = session.encryToken ?? ""
        let signKey = session.signToken ?? session.watchImei
        return try bodyParams(fields: fields, encryptionKey: key, signKey: signKey, includeSessionFields: true, includeChannel: false)
    }

    private func bodyParams(fields: [String: Any], encryptionKey: String, signKey: String, includeSessionFields: Bool, includeChannel: Bool) throws -> String {
        let timestamp = requestTimestamp()
        let encrypted = try WatchCipher.aes256CBCEncryptHex(plain: WatchPy.value(fields), base64Key: encryptionKey)
        var signatureFields = fields.mapValues(WatchPy.scalarString)
        signatureFields["watchImei"] = session.watchImei
        signatureFields["reqTimestamp"] = timestamp
        if includeSessionFields {
            signatureFields["identifierType"] = session.identifierType ?? ""
            signatureFields["objective"] = session.objective ?? ""
            signatureFields["identifier"] = session.identifier ?? ""
            signatureFields["appChannel"] = session.appChannel ?? ""
            signatureFields["vehicleBrand"] = session.vehicleBrand ?? ""
        } else if includeChannel, let channel = session.appChannel {
            signatureFields["appChannel"] = channel
        }
        let sign = WatchCipher.buildWatchSign(parameters: signatureFields, signKey: signKey)
        var outer: [(String, Any?)] = [
            ("encryData", encrypted), ("reqTimestamp", timestamp),
            ("watchImei", session.watchImei), ("sign", sign)
        ]
        if includeSessionFields {
            if let value = session.identifier { outer.append(("identifier", value)) }
            if let value = session.identifierType { outer.append(("identifierType", value)) }
            if let value = session.objective { outer.append(("objective", value)) }
            if let value = session.vehicleBrand { outer.append(("vehicleBrand", value)) }
            if let value = session.appChannel { outer.append(("appChannel", value)) }
        } else if includeChannel, let value = session.appChannel {
            outer.append(("appChannel", value))
        }
        return try WatchPy.object(outer)
    }

    private func watchInfoBody(extra: [String: String] = [:]) -> String {
        let timestamp = requestTimestamp()
        var fields: [String: String] = [
            "watchImei": session.watchImei,
            "watchModel": session.watchModel,
            "watchBrand": session.watchBrand,
            "watchName": session.watchName,
            "reqTimestamp": timestamp,
            "watchAppVersion": "470",
            "watchOs": "ANDROID"
        ]
        fields.merge(extra) { _, new in new }
        let sign = WatchCipher.buildWatchSign(parameters: fields, signKey: session.watchImei)
        fields["sign"] = sign
        return (try? WatchPy.value(fields)) ?? "{}"
    }

    private func requestTimestamp() -> String {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        return String(now + (session.timeBaseMilliseconds ?? 0))
    }

    private func post(path: String, body: String) async throws -> Data {
        let timestamp = requestTimestamp()
        return try await http.post(path: path, body: body, envelope: .init(device: ["watchImei": session.watchImei], serviceTime: timestamp))
    }

    private func unwrapTransport(_ data: Data) throws -> [String: AnySendable] {
        guard var envelope = try? JSONDecoder().decode([String: AnySendable].self, from: data) else {
            throw WatchAPIError.invalidResponse
        }
        if let code = envelope["code"]?.stringValue, !code.isEmpty { return envelope }
        guard let encrypted = firstString(envelope, keys: ["respondData", "response"]), !encrypted.isEmpty else { return envelope }
        let decoded = try transport.decrypt(cipher: encrypted)
        guard let plainData = decoded.data(using: .utf8),
              let inner = try? JSONDecoder().decode([String: AnySendable].self, from: plainData) else { return envelope }
        envelope = inner
        return envelope
    }

    private func business(_ data: Data, encryptionKey: String) throws -> [String: AnySendable] {
        let envelope = try unwrapTransport(data)
        if let code = envelope["code"]?.stringValue, !code.isEmpty, code != "0" {
            throw WatchAPIError.apiCode(code, envelope["message"]?.stringValue)
        }
        guard let encrypted = firstString(envelope, keys: ["respondData", "response"]), !encrypted.isEmpty else { return [:] }
        let plaintext = try WatchCipher.aes256CBCDecryptHex(cipherHex: encrypted, base64Key: encryptionKey)
        guard let responseData = plaintext.data(using: .utf8),
              let object = try? JSONDecoder().decode([String: AnySendable].self, from: responseData) else {
            throw WatchAPIError.invalidResponse
        }
        return object
    }

    private func firstString(_ object: [String: AnySendable], keys: [String]) -> String? {
        for key in keys { if let value = object[key]?.stringValue, !value.isEmpty { return value } }
        return nil
    }

    private func updateSession(from response: [String: AnySendable]) {
        session.signToken = response["signToken"]?.stringValue ?? session.signToken
        session.encryToken = response["encryToken"]?.stringValue ?? session.encryToken
        session.appChannel = response["appChannel"]?.stringValue ?? session.appChannel
        session.identifier = response["identifier"]?.stringValue ?? session.identifier
        session.identifierType = response["identifierType"]?.stringValue ?? session.identifierType
        session.objective = response["objective"]?.stringValue ?? session.objective
        session.vehicleBrand = response["vehicleBrand"]?.stringValue ?? session.vehicleBrand
        session.appVersion = response["appVersion"]?.stringValue ?? session.appVersion
        session.softType = response["softType"]?.stringValue ?? session.softType
        session.terminalType = response["terminalType"]?.stringValue ?? session.terminalType
        session.passWord = response["passWord"]?.stringValue ?? session.passWord
        session.support = response["support"]?.stringValue ?? session.support
    }
}

private extension AnySendable {
    var stringValue: String? {
        switch self {
        case .string(let value): return value
        case .number(let value):
            if value.rounded() == value { return String(Int64(value)) }
            return String(value)
        case .bool(let value): return value ? "true" : "false"
        case .object, .array, .null: return nil
        }
    }
}
