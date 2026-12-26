import Foundation

enum SnapshotSource: String, Codable { case cloud, bluetooth, cache }
enum DoorState: String, Codable { case locked, unlocked, open, unknown }
enum VehicleAction: String, Codable { case lock, unlock, refreshStatus }
enum CommandState: String, Codable { case queued, submitted, confirmed, failed, timedOut }

struct Vehicle: Codable, Identifiable, Equatable {
    let id: String
    var displayName: String
    var modelName: String?
    var plateMasked: String?
    var imageURL: URL?
}

struct GeoPoint: Codable, Equatable {
    var latitude: Double
    var longitude: Double
}

struct VehicleSnapshot: Codable, Equatable {
    var vehicleID: String
    var capturedAt: Date
    var source: SnapshotSource
    var isLocked: Bool?
    var doors: [DoorState] = []
    var batteryPercent: Int?
    var rangeKm: Double?
    var charging: Bool?
    var location: GeoPoint?
}

struct CheckInRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var points: Int?
    var succeeded: Bool
}

struct EnergySample: Codable, Identifiable {
    var id: UUID = UUID()
    var timestamp: Date
    var value: Double
    var unit: String
}

struct Footprint: Codable, Identifiable {
    var id: UUID = UUID()
    var coordinate: GeoPoint
    var timestamp: Date
    var label: String?
}

struct CommandRecord: Codable, Identifiable {
    var id: UUID = UUID()
    var vehicleID: String
    var action: VehicleAction
    var source: SnapshotSource
    var createdAt: Date = .now
    var state: CommandState
    var message: String?
}

struct DiagnosticEvent: Codable, Identifiable {
    var id: UUID = UUID()
    var timestamp: Date = .now
    var category: String
    var redactedMessage: String
}
