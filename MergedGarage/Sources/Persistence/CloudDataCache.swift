import CryptoKit
import Foundation

struct CloudCachedValue<Value> {
    enum Origin { case network, staleCache }
    let value: Value
    let storedAt: Date
    let origin: Origin
}

/// UserDefaults holds only encoded application data, never tokens or login credentials.
final class CloudDataCache {
    private struct Envelope<Value: Codable>: Codable {
        let storedAt: Date
        let value: Value
    }
    private let defaults: UserDefaults
    private let prefix: String

    init(defaults: UserDefaults = .standard, prefix: String = "cloud.readcache.v1") {
        self.defaults = defaults
        self.prefix = prefix
    }

    func save<Value: Codable>(_ value: Value, for logicalKey: String, at date: Date = .now) throws {
        let envelope = Envelope(storedAt: date, value: value)
        defaults.set(try JSONEncoder().encode(envelope), forKey: storageKey(logicalKey))
    }

    func load<Value: Codable>(_ type: Value.Type, for logicalKey: String) -> CloudCachedValue<Value>? {
        guard let data = defaults.data(forKey: storageKey(logicalKey)),
              let envelope = try? JSONDecoder().decode(Envelope<Value>.self, from: data) else { return nil }
        return CloudCachedValue(value: envelope.value, storedAt: envelope.storedAt, origin: .staleCache)
    }

    func removeAll() {
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(prefix + ".") {
            defaults.removeObject(forKey: key)
        }
    }

    private func storageKey(_ logicalKey: String) -> String {
        let digest = SHA256.hash(data: Data(logicalKey.utf8)).map { String(format: "%02x", $0) }.joined()
        return prefix + "." + digest
    }
}
