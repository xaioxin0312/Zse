import Foundation
import ActivityKit

struct GarageActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var vehicleName: String
        var isLocked: Bool?
        var statusText: String
        var updatedAt: Date
    }
    var vehicleName: String
}
