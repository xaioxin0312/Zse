import Foundation

protocol VehicleEnergyServicing {
    func fetchEnergy(vehicleID: String, from: Date, to: Date) async throws -> [EnergySample]
}

protocol DailyCheckInServicing {
    func performCheckIn() async throws -> CheckInRecord
}

protocol VehicleCommandProviding {
    var source: SnapshotSource { get }
    func supports(_ action: VehicleAction, vehicleID: String) -> Bool
    func execute(_ action: VehicleAction, vehicleID: String) async throws -> CommandRecord
}

enum VehicleCommandRoutingError: Error, LocalizedError {
    case noVerifiedProvider
    case duplicateInFlight
    var errorDescription: String? {
        switch self {
        case .noVerifiedProvider: return "当前没有已配置的车辆控制 provider。"
        case .duplicateInFlight: return "相同车辆操作正在处理中。"
        }
    }
}

/// Single entry point for de-duplicating overlapping cloud/BLE controls.
/// Providers must be registered only after their behavior has been verified.
@MainActor
final class VehicleCommandCoordinator {
    private let providers: [VehicleCommandProviding]
    private var inFlight: Set<String> = []

    init(providers: [VehicleCommandProviding] = []) { self.providers = providers }

    func execute(_ action: VehicleAction, vehicleID: String) async throws -> CommandRecord {
        let key = "\(vehicleID):\(action.rawValue)"
        guard !inFlight.contains(key) else { throw VehicleCommandRoutingError.duplicateInFlight }
        guard let provider = providers.first(where: { $0.supports(action, vehicleID: vehicleID) }) else {
            throw VehicleCommandRoutingError.noVerifiedProvider
        }
        inFlight.insert(key)
        defer { inFlight.remove(key) }
        return try await provider.execute(action, vehicleID: vehicleID)
    }
}

/// Contract-only cloud action adapter. Implement request fields/confirmation after test capture.
struct UnconfiguredCloudCommandProvider: VehicleCommandProviding {
    let source: SnapshotSource = .cloud
    func supports(_ action: VehicleAction, vehicleID: String) -> Bool { false }
    func execute(_ action: VehicleAction, vehicleID: String) async throws -> CommandRecord {
        throw VehicleCommandRoutingError.noVerifiedProvider
    }
}
