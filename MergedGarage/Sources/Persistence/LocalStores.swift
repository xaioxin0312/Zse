import Foundation

final class UserDefaultsRuleStore: AutomationRuleStoring {
    private let defaults: UserDefaults
    private let key: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard, key: String = "automation.rules.v1") {
        self.defaults = defaults
        self.key = key
    }

    func load() -> [AutomationRule] {
        guard let data = defaults.data(forKey: key), let rules = try? decoder.decode([AutomationRule].self, from: data) else { return [] }
        return rules
    }

    func save(_ rules: [AutomationRule]) throws {
        defaults.set(try encoder.encode(rules), forKey: key)
    }
}

final class DiagnosticLogStore {
    private(set) var events: [DiagnosticEvent] = []
    private let limit: Int

    init(limit: Int = 500) { self.limit = limit }

    func append(category: String, redactedMessage: String) {
        events.append(DiagnosticEvent(category: category, redactedMessage: redactedMessage))
        if events.count > limit { events.removeFirst(events.count - limit) }
    }
}
