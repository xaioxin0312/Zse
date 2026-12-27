import Foundation

public struct WatchPairingRequest: Sendable {
    public let uuid: String
    public let qrURL: URL

    public init(uuid: String, qrURL: URL) {
        self.uuid = uuid
        self.qrURL = qrURL
    }
}

public enum WatchPairingState: Sendable, Equatable {
    case waiting(codeStatus: String?)
    case authorized
}

public enum WatchLoginError: Error, LocalizedError {
    case missingQRCodeUUID
    case invalidQRCodeURL
    case authorizationNotReady
    case sessionTokensMissing

    public var errorDescription: String? {
        switch self {
        case .missingQRCodeUUID: return "二维码响应未包含 uuid"
        case .invalidQRCodeURL: return "二维码 URL 构造失败"
        case .authorizationNotReady: return "二维码授权还未完成"
        case .sessionTokensMissing: return "getToken 响应缺少会话 token"
        }
    }
}

/// Coordinates the recovered QR login endpoints. It never logs or returns token values.
public final class WatchLoginCoordinator {
    private let client: WatchApiClient
    private let store: WatchSessionStore

    public init(client: WatchApiClient, store: WatchSessionStore = WatchSessionStore()) {
        self.client = client
        self.store = store
    }

    public func beginPairing() async throws -> WatchPairingRequest {
        // Android treats server-time failure as non-fatal and continues with local time.
        _ = try? await client.serverTime()
        let response = try await client.createQrCode()
        guard let uuid = response["uuid"]?.stringValue, !uuid.isEmpty else {
            throw WatchLoginError.missingQRCodeUUID
        }
        guard let url = URL(string: "watchQRCode://yangwang=SEC_PRE\(uuid)") else {
            throw WatchLoginError.invalidQRCodeURL
        }
        return WatchPairingRequest(uuid: uuid, qrURL: url)
    }

    public func poll(uuid: String) async throws -> WatchPairingState {
        let response = try await client.qrCodeStatus(uuid: uuid)
        let session = client.currentSession()
        if let channel = session.appChannel, !channel.isEmpty {
            return .authorized
        }
        return .waiting(codeStatus: response["codeStatus"]?.stringValue)
    }

    public func finishPairing(uuid: String) async throws -> WatchSession {
        let current = client.currentSession()
        guard let channel = current.appChannel, !channel.isEmpty else {
            throw WatchLoginError.authorizationNotReady
        }
        _ = try await client.getToken(uuid: uuid)
        let updated = client.currentSession()
        guard let signToken = updated.signToken, !signToken.isEmpty,
              let encryToken = updated.encryToken, !encryToken.isEmpty else {
            throw WatchLoginError.sessionTokensMissing
        }
        try store.save(updated)
        return updated
    }

    public func restoreSession() throws -> WatchSession? {
        guard let session = try store.load() else { return nil }
        client.setSession(session)
        return session
    }

    public func clearSession() throws {
        try store.clear()
        client.setSession(WatchSession(watchImei: client.currentSession().watchImei))
    }
}

private extension AnySendable {
    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }
}
