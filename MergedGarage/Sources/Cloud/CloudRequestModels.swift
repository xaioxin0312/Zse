import Foundation

enum CloudHTTPMethod: String { case get = "GET", post = "POST", put = "PUT", patch = "PATCH", delete = "DELETE" }

struct CloudVehicleQuery { let vehicleID: String }
struct CloudEnergyQuery { let vehicleID: String; let from: Date; let to: Date }
struct CloudCommandIntent { let vehicleID: String; let action: VehicleAction }

/// A mapper returns the complete route/method/body only after the capture contract is known.
struct CloudRequestDescriptor {
    let relativePath: String
    let method: CloudHTTPMethod
    let body: Data?
    var headers: [String: String] = [:]
}

protocol CloudBusinessDTOMapper {
    func vehicleListRequest(route: String) throws -> CloudRequestDescriptor
    func snapshotRequest(route: String, query: CloudVehicleQuery) throws -> CloudRequestDescriptor
    func energyRequest(route: String, query: CloudEnergyQuery) throws -> CloudRequestDescriptor
    func commandRequest(route: String, intent: CloudCommandIntent) throws -> CloudRequestDescriptor
    func decodeVehicles(_ data: Data) throws -> [Vehicle]
    func decodeSnapshot(_ data: Data) throws -> VehicleSnapshot
    func decodeEnergy(_ data: Data) throws -> [EnergySample]
    func decodeCommand(_ data: Data, intent: CloudCommandIntent) throws -> CommandRecord
}

struct UnconfiguredCloudDTOMapper: CloudBusinessDTOMapper {
    private func pending<T>() throws -> T { throw CloudServiceError.dtoMappingNotConfigured }
    func vehicleListRequest(route: String) throws -> CloudRequestDescriptor { try pending() }
    func snapshotRequest(route: String, query: CloudVehicleQuery) throws -> CloudRequestDescriptor { try pending() }
    func energyRequest(route: String, query: CloudEnergyQuery) throws -> CloudRequestDescriptor { try pending() }
    func commandRequest(route: String, intent: CloudCommandIntent) throws -> CloudRequestDescriptor { try pending() }
    func decodeVehicles(_ data: Data) throws -> [Vehicle] { try pending() }
    func decodeSnapshot(_ data: Data) throws -> VehicleSnapshot { try pending() }
    func decodeEnergy(_ data: Data) throws -> [EnergySample] { try pending() }
    func decodeCommand(_ data: Data, intent: CloudCommandIntent) throws -> CommandRecord { try pending() }
}
