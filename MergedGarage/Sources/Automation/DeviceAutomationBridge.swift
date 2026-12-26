import Foundation

@MainActor
final class DeviceAutomationBridge {
    private let ble: BLEMonitor
    private let beacon: BeaconMonitor
    private let rssi: RSSICollector
    private let rules: AutomationRuleEngine
    private let logs: DiagnosticLogging
    var vehicleIDForPeripheral: ((UUID) -> String?)?
    var vehicleIDForRegion: ((String) -> String?)?

    init(ble: BLEMonitor, beacon: BeaconMonitor, rssi: RSSICollector,
         rules: AutomationRuleEngine, logs: DiagnosticLogging) {
        self.ble = ble; self.beacon = beacon; self.rssi = rssi; self.rules = rules; self.logs = logs
        ble.onRSSI = { [weak self] identifier, value in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.rssi.consume(peripheralID: identifier, rssi: value)
            }
        }
        rssi.onSample = { [weak self] sample in
            Task { @MainActor [weak self] in
                guard let self, let vehicleID = self.vehicleIDForPeripheral?(sample.peripheralID) else { return }
                await self.rules.consume(VehicleEvent(vehicleID: vehicleID, kind: .rssi(Double(sample.rssi)), timestamp: sample.capturedAt))
            }
        }
        rssi.onThresholdCrossing = nil // Rule thresholds are per-rule and must be measured/entered explicitly.
        beacon.onRegionEvent = { [weak self] event in
            Task { @MainActor [weak self] in
                guard let self else { return }
                try? self.logs.append(category: "beacon-region", message: "inside=\(event.inside) initial=\(event.isInitialState)", at: event.updatedAt)
                guard !event.isInitialState, let vehicleID = self.vehicleIDForRegion?(event.identifier) else { return }
                let kind: VehicleEvent.Kind = event.inside ? .beaconEnter : .beaconExit
                await self.rules.consume(VehicleEvent(vehicleID: vehicleID, kind: kind, timestamp: event.updatedAt))
            }
        }
        ble.onDiagnostic = { [weak self] message in
            Task { @MainActor [weak self] in try? self?.logs.append(category: "ble", message: message, at: .now) }
        }
        beacon.onDiagnostic = { [weak self] message in
            Task { @MainActor [weak self] in try? self?.logs.append(category: "beacon", message: message, at: .now) }
        }
    }
}
