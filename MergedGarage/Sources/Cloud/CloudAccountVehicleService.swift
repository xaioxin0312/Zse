import Foundation

struct CloudAPIConfiguration {
    /// 【待真机实测回填】Set only from reviewed request samples; keep nil until then.
    var baseURL: URL?
    var routes: Routes

    struct Routes {
        var login: String?
        var refresh: String?
        var vehicles: String?
        var snapshot: String?
        var energy: String?
        var command: String?
    }

    static let unconfigured = CloudAPIConfiguration(
        baseURL: nil,
        routes: .init(login: nil, refresh: nil, vehicles: nil, snapshot: nil, energy: nil, command: nil)
    )
}

/// Opaque auth session. The auth adapter owns header/cookie/signature semantics.
struct CloudSession: Codable {
    var accessToken: String?
    var refreshToken: String?
    var expiresAt: Date?
}

protocol CloudAccountVehicleServicing {
    func signIn(username: String, password: String) async throws -> CloudSession
    func fetchVehicles() async throws -> CloudCachedValue<[Vehicle]>
    func fetchSnapshot(vehicleID: String) async throws -> CloudCachedValue<VehicleSnapshot>
    func fetchEnergy(vehicleID: String, from: Date, to: Date) async throws -> CloudCachedValue<[EnergySample]>
    func send(_ action: VehicleAction, vehicleID: String) async throws -> CommandRecord
    func signOut() async throws
}

enum CloudServiceError: Error, LocalizedError {
    case endpointNotConfigured
    case invalidResponse
    case httpStatus(Int)
    case unauthorized
    case authenticationNotConfigured
    case dtoMappingNotConfigured
    case sessionMissing
    case sessionExpired

    var errorDescription: String? {
        switch self {
        case .endpointNotConfigured: return "云端接口地址待补充（待真机实测回填）"
        case .invalidResponse: return "云端响应格式无效"
        case .httpStatus(let code): return "云端请求失败（HTTP \(code)）"
        case .unauthorized: return "云端会话需要重新登录"
        case .authenticationNotConfigured: return "鉴权映射待真机实测回填"
        case .dtoMappingNotConfigured: return "请求/响应 DTO 映射待真机实测回填"
        case .sessionMissing: return "尚无已保存的云端会话"
        case .sessionExpired: return "会话已过期，需重新登录"
        }
    }
}

/// Cloud service coordinates transport, token refresh, DTO mapping and stale-cache fallback.
/// Endpoint paths, auth fields/headers, signatures and JSON keys remain deliberately unset.
final class CloudAccountVehicleService: CloudAccountVehicleServicing {
    private let configuration: CloudAPIConfiguration
    private let network: CloudNetworkClient
    private let authentication: CloudAuthenticationFlow
    private let mapper: CloudBusinessDTOMapper
    private let tokens: CloudTokenManager
    private let cache: CloudDataCache

    init(
        configuration: CloudAPIConfiguration = .unconfigured,
        authentication: CloudAuthenticationFlow = UnconfiguredCloudAuthenticationFlow(),
        mapper: CloudBusinessDTOMapper = UnconfiguredCloudDTOMapper(),
        tokens: CloudTokenManager = CloudTokenManager(),
        cache: CloudDataCache = CloudDataCache(),
        session: URLSession = .shared
    ) {
        self.configuration = configuration
        self.network = CloudNetworkClient(baseURL: configuration.baseURL, session: session)
        self.authentication = authentication
        self.mapper = mapper
        self.tokens = tokens
        self.cache = cache
    }

    func signIn(username: String, password: String) async throws -> CloudSession {
        guard configuration.routes.login != nil else { throw CloudServiceError.endpointNotConfigured }
        let result = try await authentication.signIn(
            CloudCredentials(account: username, password: password), configuration: configuration, client: network
        )
        try await tokens.store(result)
        return result
    }

    func fetchVehicles() async throws -> CloudCachedValue<[Vehicle]> {
        guard let route = configuration.routes.vehicles else { throw CloudServiceError.endpointNotConfigured }
        let descriptor = try mapper.vehicleListRequest(route: route)
        do {
            let data = try await sendAuthorized(descriptor)
            let value = try mapper.decodeVehicles(data)
            try cache.save(value, for: "vehicles")
            return CloudCachedValue(value: value, storedAt: .now, origin: .network)
        } catch let error as URLError {
            if let old: CloudCachedValue<[Vehicle]> = cache.load([Vehicle].self, for: "vehicles") { return old }
            throw error
        }
    }

    func fetchSnapshot(vehicleID: String) async throws -> CloudCachedValue<VehicleSnapshot> {
        guard let route = configuration.routes.snapshot else { throw CloudServiceError.endpointNotConfigured }
        let descriptor = try mapper.snapshotRequest(route: route, query: CloudVehicleQuery(vehicleID: vehicleID))
        let cacheKey = "snapshot:" + vehicleID
        do {
            let data = try await sendAuthorized(descriptor)
            let value = try mapper.decodeSnapshot(data)
            try cache.save(value, for: cacheKey)
            return CloudCachedValue(value: value, storedAt: .now, origin: .network)
        } catch let error as URLError {
            if let old: CloudCachedValue<VehicleSnapshot> = cache.load(VehicleSnapshot.self, for: cacheKey) { return old }
            throw error
        }
    }

    func fetchEnergy(vehicleID: String, from: Date, to: Date) async throws -> CloudCachedValue<[EnergySample]> {
        guard let route = configuration.routes.energy else { throw CloudServiceError.endpointNotConfigured }
        let query = CloudEnergyQuery(vehicleID: vehicleID, from: from, to: to)
        let descriptor = try mapper.energyRequest(route: route, query: query)
        let cacheKey = "energy:\(vehicleID):\(from.timeIntervalSince1970):\(to.timeIntervalSince1970)"
        do {
            let data = try await sendAuthorized(descriptor)
            let value = try mapper.decodeEnergy(data)
            try cache.save(value, for: cacheKey)
            return CloudCachedValue(value: value, storedAt: .now, origin: .network)
        } catch let error as URLError {
            if let old: CloudCachedValue<[EnergySample]> = cache.load([EnergySample].self, for: cacheKey) { return old }
            throw error
        }
    }

    func send(_ action: VehicleAction, vehicleID: String) async throws -> CommandRecord {
        guard let route = configuration.routes.command else { throw CloudServiceError.endpointNotConfigured }
        let intent = CloudCommandIntent(vehicleID: vehicleID, action: action)
        let descriptor = try mapper.commandRequest(route: route, intent: intent)
        let data = try await sendAuthorized(descriptor)
        return try mapper.decodeCommand(data, intent: intent)
    }

    func signOut() async throws {
        try await tokens.clear()
        cache.removeAll()
    }

    private func sendAuthorized(_ descriptor: CloudRequestDescriptor) async throws -> Data {
        var token = try await tokens.sessionForRequest(flow: authentication, configuration: configuration, client: network)
        var payload = try await send(descriptor, token: token)
        if payload.response.statusCode == 401 {
            token = try await tokens.refreshAfterUnauthorized(flow: authentication, configuration: configuration, client: network)
            payload = try await send(descriptor, token: token)
        }
        guard (200..<300).contains(payload.response.statusCode) else {
            if payload.response.statusCode == 401 { throw CloudServiceError.unauthorized }
            throw CloudServiceError.httpStatus(payload.response.statusCode)
        }
        return payload.data
    }

    private func send(_ descriptor: CloudRequestDescriptor, token: CloudSession) async throws -> CloudHTTPPayload {
        var headers = descriptor.headers
        authentication.authorizationHeaders(for: token).forEach { headers[$0.key] = $0.value }
        return try await network.send(
            relativePath: descriptor.relativePath,
            method: descriptor.method.rawValue,
            body: descriptor.body,
            headers: headers
        )
    }
}
