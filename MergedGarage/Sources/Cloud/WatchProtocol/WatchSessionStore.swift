import Foundation

public final class WatchSessionStore {
    private let keychain: KeychainCredentialStore
    private let account = "watch.protocol.session.v1"

    public init() {
        self.keychain = KeychainCredentialStore()
    }

    init(keychain: KeychainCredentialStore) {
        self.keychain = keychain
    }

    public func save(_ session: WatchSession) throws {
        let data = try JSONEncoder().encode(session)
        try keychain.save(data, account: account)
    }

    public func load() throws -> WatchSession? {
        guard let data = try keychain.read(account: account) else { return nil }
        return try JSONDecoder().decode(WatchSession.self, from: data)
    }

    public func clear() throws {
        try keychain.delete(account: account)
    }
}
