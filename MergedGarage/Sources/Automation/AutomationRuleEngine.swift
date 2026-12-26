import Foundation

protocol AutomationRuleStoring {
    func load() -> [AutomationRule]
    func save(_ rules: [AutomationRule]) throws
}
struct RuleCondition: Codable, Equatable {
    enum Field: String, Codable { case rssi, isLocked, charging, beaconInside }
    enum Comparator: String, Codable { case lessThan, greaterThan, equals }
    var field: Field
    var comparator: Comparator
    var numericValue: Double?
    var booleanValue: Bool?
}
enum RuleTrigger: String, Codable { case beaconEnter, beaconExit, rssiThreshold, manual }
enum RuleAction: String, Codable { case requestLock, requestUnlock, notifyOnly }
struct AutomationRule: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var name: String
    var enabled: Bool = false
    var trigger: RuleTrigger
    var conditions: [RuleCondition] = []
    var action: RuleAction
    var cooldownSeconds: TimeInterval = 60 // Scaffold setting, not a measured vehicle parameter.
    var vehicleID: String? = nil // Existing v1 rules without a binding remain inactive.

    private enum CodingKeys: String, CodingKey { case id, name, enabled, trigger, conditions, action, cooldownSeconds, vehicleID }
    init(id: UUID = UUID(), name: String, enabled: Bool = false, trigger: RuleTrigger,
         conditions: [RuleCondition] = [], action: RuleAction, cooldownSeconds: TimeInterval = 60,
         vehicleID: String? = nil) {
        self.id = id; self.name = name; self.enabled = enabled; self.trigger = trigger
        self.conditions = conditions; self.action = action; self.cooldownSeconds = cooldownSeconds; self.vehicleID = vehicleID
    }
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        enabled = try values.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        trigger = try values.decode(RuleTrigger.self, forKey: .trigger)
        conditions = try values.decodeIfPresent([RuleCondition].self, forKey: .conditions) ?? []
        action = try values.decode(RuleAction.self, forKey: .action)
        cooldownSeconds = try values.decodeIfPresent(TimeInterval.self, forKey: .cooldownSeconds) ?? 60
        vehicleID = try values.decodeIfPresent(String.self, forKey: .vehicleID)
    }
    func encode(to encoder: Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id); try values.encode(name, forKey: .name)
        try values.encode(enabled, forKey: .enabled); try values.encode(trigger, forKey: .trigger)
        try values.encode(conditions, forKey: .conditions); try values.encode(action, forKey: .action)
        try values.encode(cooldownSeconds, forKey: .cooldownSeconds); try values.encodeIfPresent(vehicleID, forKey: .vehicleID)
    }
}
struct VehicleEvent {
    enum Kind { case beaconEnter, beaconExit, rssi(Double), status(VehicleSnapshot), manual }
    var vehicleID: String
    var kind: Kind
    var timestamp: Date = .now
}
enum AutomationExecutionOutcome: String { case dryRun, notificationDelivered, providerNotConfigured }
@MainActor
protocol AutomationActionExecuting {
    func execute(_ action: RuleAction, vehicleID: String, ruleID: UUID) async -> AutomationExecutionOutcome
}
@MainActor
struct NoopAutomationExecutor: AutomationActionExecuting {
    func execute(_ action: RuleAction, vehicleID: String, ruleID: UUID) async -> AutomationExecutionOutcome {
        // 【待真机实测回填】No native BLE frame or vehicle command is supplied.
        return .dryRun
    }
}
@MainActor
struct DiagnosticAutomationExecutor: AutomationActionExecuting {
    let notify: ((String) -> Void)?
    func execute(_ action: RuleAction, vehicleID: String, ruleID: UUID) async -> AutomationExecutionOutcome {
        if action == .notifyOnly {
            guard let notify else { return .dryRun }
            notify("自动化条件已满足") // App-local callback, not an OS notification authorization.
            return .notificationDelivered
        }
        return .providerNotConfigured
    }
}
enum RuleValidationError: Error { case invalidRule }

/// Main-actor serial event evaluation. No polling or assumed background execution.
@MainActor
final class AutomationRuleEngine {
    private struct Context { var snapshot: VehicleSnapshot?; var rssi: (Double, Date)?; var region: (Bool, Date)? }
    private static let stateKey = "automation.attempts.v1"
    private let store: AutomationRuleStoring
    private let executor: AutomationActionExecuting
    private let log: DiagnosticLogging?
    private let defaults: UserDefaults
    private var lastAttempt: [String: Date]
    private var rssiWasTrue: [UUID: Bool] = [:]
    private var inFlight: Set<String> = []
    private var context: [String: Context] = [:]
    private let maximumEventAge: TimeInterval
    private let debounceInterval: TimeInterval

    init(store: AutomationRuleStoring, executor: AutomationActionExecuting? = nil,
         log: DiagnosticLogging? = nil, debounceInterval: TimeInterval = 3,
         maximumEventAge: TimeInterval = 30, defaults: UserDefaults = .standard) {
        self.store = store; self.executor = executor ?? NoopAutomationExecutor(); self.log = log
        self.defaults = defaults
        self.maximumEventAge = max(1, maximumEventAge)
        self.debounceInterval = max(0, debounceInterval)
        if let data = defaults.data(forKey: Self.stateKey), let saved = try? JSONDecoder().decode([String: Date].self, from: data) {
            lastAttempt = saved
        } else { lastAttempt = [:] }
    }
    func rules() -> [AutomationRule] { store.load() }
    func save(_ rules: [AutomationRule]) throws {
        guard Set(rules.map(\.id)).count == rules.count else { throw RuleValidationError.invalidRule }
        for rule in rules {
            guard rule.cooldownSeconds.isFinite, rule.cooldownSeconds >= 0,
                  !rule.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw RuleValidationError.invalidRule }
            if rule.enabled {
                guard let id = rule.vehicleID, !id.isEmpty else { throw RuleValidationError.invalidRule }
                if case .rssiThreshold = rule.trigger {
                    guard rule.conditions.contains(where: { $0.field == .rssi && $0.numericValue != nil }) else { throw RuleValidationError.invalidRule }
                }
            }
            for condition in rule.conditions where condition.field == .rssi {
                // 【待真机实测回填】User must explicitly enter a measured RSSI threshold.
                guard let value = condition.numericValue, value.isFinite, (-127 ... -1).contains(value) else { throw RuleValidationError.invalidRule }
            }
        }
        try store.save(rules)
        rssiWasTrue.removeAll()
    }
    func triggerManual(ruleID: UUID, vehicleID: String) async {
        await evaluate(VehicleEvent(vehicleID: vehicleID, kind: .manual), onlyRuleID: ruleID)
    }
    func consume(_ event: VehicleEvent) async { await evaluate(event, onlyRuleID: nil) }
    func resetContext() { context.removeAll(); rssiWasTrue.removeAll() }

    private func evaluate(_ event: VehicleEvent, onlyRuleID: UUID?) async {
        let now = Date()
        guard !event.vehicleID.isEmpty,
              event.timestamp.timeIntervalSince(now) <= 1,
              now.timeIntervalSince(event.timestamp) <= maximumEventAge else { return }
        var current = context[event.vehicleID] ?? Context()
        switch event.kind {
        case .status(let value):
            guard value.vehicleID == event.vehicleID else { return }
            current.snapshot = value
        case .rssi(let value):
            guard value.isFinite, (-127 ... -1).contains(value) else { return }
            current.rssi = (value, event.timestamp)
        case .beaconEnter: current.region = (true, event.timestamp)
        case .beaconExit: current.region = (false, event.timestamp)
        case .manual: break
        }
        context[event.vehicleID] = current
        for rule in store.load() where rule.enabled && rule.vehicleID == event.vehicleID &&
            (onlyRuleID == nil || rule.id == onlyRuleID) && matches(rule.trigger, event: event) {
            guard rule.cooldownSeconds.isFinite, rule.cooldownSeconds >= 0 else { continue }
            let passes = conditionsPass(rule, context: current, now: now)
            if rule.trigger == .rssiThreshold {
                let before = rssiWasTrue[rule.id]
                rssiWasTrue[rule.id] = passes
                guard before == false, passes else { continue } // First sample only establishes baseline.
            } else if !passes { continue }
            let key = rule.id.uuidString
            guard !inFlight.contains(event.vehicleID) else { continue }
            if let previous = lastAttempt[key], now.timeIntervalSince(previous) < max(rule.cooldownSeconds, debounceInterval) { continue }
            lastAttempt[key] = now
            if let encoded = try? JSONEncoder().encode(lastAttempt) { defaults.set(encoded, forKey: Self.stateKey) }
            inFlight.insert(event.vehicleID)
            let result = await executor.execute(rule.action, vehicleID: event.vehicleID, ruleID: rule.id)
            inFlight.remove(event.vehicleID)
            try? log?.append(category: "automation", message: "action=\(rule.action.rawValue) result=\(result.rawValue)", at: now)
        }
    }
    private func matches(_ trigger: RuleTrigger, event: VehicleEvent) -> Bool {
        switch (trigger, event.kind) {
        case (.beaconEnter, .beaconEnter), (.beaconExit, .beaconExit), (.rssiThreshold, .rssi(_)), (.manual, .manual): return true
        default: return false
        }
    }
    private func fresh(_ date: Date, now: Date) -> Bool {
        date.timeIntervalSince(now) <= 1 && now.timeIntervalSince(date) <= maximumEventAge
    }
    private func conditionsPass(_ rule: AutomationRule, context: Context, now: Date) -> Bool {
        if rule.trigger == .rssiThreshold && !rule.conditions.contains(where: { $0.field == .rssi && $0.numericValue != nil }) { return false }
        return rule.conditions.allSatisfy { condition in
            switch condition.field {
            case .rssi:
                guard let (value, date) = context.rssi, fresh(date, now: now),
                      let target = condition.numericValue, target.isFinite else { return false }
                switch condition.comparator { case .lessThan: return value < target; case .greaterThan: return value > target; case .equals: return value == target }
            case .isLocked, .charging:
                guard let snapshot = context.snapshot, fresh(snapshot.capturedAt, now: now),
                      let expected = condition.booleanValue, condition.comparator == .equals else { return false }
                let value = condition.field == .isLocked ? snapshot.isLocked : snapshot.charging
                return value == expected
            case .beaconInside:
                guard let (value, date) = context.region, fresh(date, now: now),
                      let expected = condition.booleanValue, condition.comparator == .equals else { return false }
                return value == expected
            }
        }
    }
}
