import Foundation

struct RSSISample: Codable, Identifiable {
    var id: UUID = UUID()
    var peripheralID: UUID
    var rssi: Int
    var capturedAt: Date
}
struct RSSITriggerConfiguration {
    /// 【待真机实测回填】No operational threshold or stability count assumed.
    var threshold: Int? = nil
    var requiredConsecutiveSamples: Int? = nil
    var minimumInterval: TimeInterval = 2 // UI throttling only, not protocol cadence.
}
final class RSSICollector {
    var onSample: ((RSSISample) -> Void)?
    var onThresholdCrossing: ((RSSISample, Bool) -> Void)?
    private let configuration: RSSITriggerConfiguration
    private let historyLimit: Int
    private var samples: [UUID: [RSSISample]] = [:]
    private var lastDelivery: [UUID: Date] = [:]
    private var consecutive: [UUID: Int] = [:]
    private var candidate: [UUID: Bool] = [:]
    private var committed: [UUID: Bool] = [:]
    init(configuration: RSSITriggerConfiguration = .init(), historyLimit: Int = 180) {
        self.configuration = configuration; self.historyLimit = max(1, historyLimit)
    }
    func consume(peripheralID: UUID, rssi: Int, at date: Date = .now) {
        guard (-127 ... -1).contains(rssi) else { return } // 127 = unavailable; 0 invalid
        if let last = lastDelivery[peripheralID], date.timeIntervalSince(last) < configuration.minimumInterval { return }
        if samples[peripheralID] == nil, samples.count >= 100 { return }
        lastDelivery[peripheralID] = date
        let sample = RSSISample(peripheralID: peripheralID, rssi: rssi, capturedAt: date)
        var history = samples[peripheralID, default: []]; history.append(sample)
        samples[peripheralID] = Array(history.suffix(historyLimit))
        onSample?(sample)
        guard let threshold = configuration.threshold,
              let count = configuration.requiredConsecutiveSamples, count > 0 else { return }
        let side = rssi >= threshold
        consecutive[peripheralID] = candidate[peripheralID] == side ? consecutive[peripheralID, default: 0] + 1 : 1
        candidate[peripheralID] = side
        guard consecutive[peripheralID, default: 0] >= count else { return }
        let previous = committed[peripheralID]
        committed[peripheralID] = side
        // Initial stable baseline is not a crossing.
        if let previous, previous != side { onThresholdCrossing?(sample, side) }
    }
    func history(for id: UUID) -> [RSSISample] { samples[id, default: []] }
    func removeHistory(for id: UUID) {
        samples[id] = nil; lastDelivery[id] = nil; consecutive[id] = nil
        candidate[id] = nil; committed[id] = nil
    }
}
