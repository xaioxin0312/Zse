import Foundation

/// Small offline cache; every value retains timestamp/source so stale state is visible.
final class VehicleSnapshotCache {
    private let defaults: UserDefaults
    private let prefix = "vehicle.snapshot.v1."
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func save(_ snapshot: VehicleSnapshot) throws {
        defaults.set(try encoder.encode(snapshot), forKey: prefix + snapshot.vehicleID)
    }

    func load(vehicleID: String) -> VehicleSnapshot? {
        guard let data = defaults.data(forKey: prefix + vehicleID) else { return nil }
        return try? decoder.decode(VehicleSnapshot.self, from: data)
    }

    func remove(vehicleID: String) { defaults.removeObject(forKey: prefix + vehicleID) }
}
