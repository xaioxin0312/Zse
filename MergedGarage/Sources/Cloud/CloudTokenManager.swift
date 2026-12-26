import Foundation

struct CloudCredentials { let account: String; let password: String }

/// Auth wire format is intentionally an adapter: header name, body keys, refresh rules,
/// signatures, cookies and endpoint paths remain 【待真机实测回填】.
protocol CloudAuthenticationFlow {
    func signIn(_ credentials: CloudCredentials, configuration: CloudAPIConfiguration, client: CloudNetworkClient) async throws -> CloudSession
    func refresh(_ session: CloudSession, configuration: CloudAPIConfiguration, client: CloudNetworkClient) async throws -> CloudSession
    func authorizationHeaders(for session: CloudSession) -> [String: String]
}

struct UnconfiguredCloudAuthenticationFlow: CloudAuthenticationFlow {
    func signIn(_ credentials: CloudCredentials, configuration: CloudAPIConfiguration, client: CloudNetworkClient) async throws -> CloudSession {
        throw CloudServiceError.authenticationNotConfigured
    }
    func refresh(_ session: CloudSession, configuration: CloudAPIConfiguration, client: CloudNetworkClient) async throws -> CloudSession {
        throw CloudServiceError.authenticationNotConfigured
    }
    func authorizationHeaders(for session: CloudSession) -> [String: String] { [:] }
}

/// Keychain-backed token lifecycle with single-flight actor serialization.
actor CloudTokenManager {
    private let keychain: KeychainCredentialStore
    private let accountKey: String
    private var memorySession: CloudSession?
    private let refreshLeeway: TimeInterval

    init(
        keychain: KeychainCredentialStore = KeychainCredentialStore(),
        accountKey: String = "cloud.session.bundle.v1",
        refreshLeeway: TimeInterval = 90
    ) {
        self.keychain = keychain
        self.accountKey = accountKey
        self.refreshLeeway = refreshLeeway
    }

    func store(_ session: CloudSession) throws {
        let data = try JSONEncoder().encode(session)
        try keychain.save(data, account: accountKey)
        memorySession = session
    }

    func clear() throws {
        try keychain.delete(account: accountKey)
        memorySession = nil
    }

    func current() throws -> CloudSession {
        if let memorySession { return memorySession }
        guard let data = try keychain.read(account: accountKey),
              let decoded = try? JSONDecoder().decode(CloudSession.self, from: data) else {
            throw CloudServiceError.sessionMissing
        }
        memorySession = decoded
        return decoded
    }

    func sessionForRequest(
        flow: CloudAuthenticationFlow,
        configuration: CloudAPIConfiguration,
        client: CloudNetworkClient,
        now: Date = .now
    ) async throws -> CloudSession {
        let existing = try current()
        guard let expiry = existing.expiresAt, expiry.timeIntervalSince(now) <= refreshLeeway else { return existing }
        guard existing.refreshToken != nil else { throw CloudServiceError.sessionExpired }
        let renewed = try await flow.refresh(existing, configuration: configuration, client: client)
        try store(renewed)
        return renewed
    }

    func refreshAfterUnauthorized(
        flow: CloudAuthenticationFlow,
        configuration: CloudAPIConfiguration,
        client: CloudNetworkClient
    ) async throws -> CloudSession {
        let existing = try current()
        guard existing.refreshToken != nil else { throw CloudServiceError.sessionExpired }
        let renewed = try await flow.refresh(existing, configuration: configuration, client: client)
        try store(renewed)
        return renewed
    }
}
