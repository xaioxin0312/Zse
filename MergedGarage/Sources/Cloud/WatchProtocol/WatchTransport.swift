import Foundation

public protocol WatchTransportCipher: Sendable {
    func encrypt(message: String, path: String, device: [String: String], serviceTime: String?) throws -> String
    func decrypt(cipher: String) throws -> String
}

/// WBSK is backed by the app's native CryptoTool and permutation tables.
/// Keep this adapter explicit until a native implementation is linked into the iOS target.
public struct UnconfiguredWatchTransportCipher: WatchTransportCipher {
    public init() {}

    public func encrypt(message: String, path: String, device: [String: String], serviceTime: String?) throws -> String {
        throw WatchAPIError.unsupportedTransport
    }

    public func decrypt(cipher: String) throws -> String {
        throw WatchAPIError.unsupportedTransport
    }
}

public struct WatchDeviceEnvelope: Sendable {
    public var device: [String: String]
    public var serviceTime: String?

    public init(device: [String: String] = [:], serviceTime: String? = nil) {
        self.device = device
        self.serviceTime = serviceTime
    }
}

public final class WatchHTTPClient {
    private let baseURL: URL
    private let session: URLSession
    private let transport: any WatchTransportCipher

    public init(baseURL: URL, session: URLSession = .shared, transport: any WatchTransportCipher = UnconfiguredWatchTransportCipher()) {
        self.baseURL = baseURL
        self.session = session
        self.transport = transport
    }

    public func post(path: String, body: String, envelope: WatchDeviceEnvelope = .init()) async throws -> Data {
        guard let url = URL(string: path, relativeTo: baseURL)?.absoluteURL else { throw WatchAPIError.invalidURL }
        let wrapped = try transport.encrypt(message: body, path: path, device: envelope.device, serviceTime: envelope.serviceTime)
        let requestBody = try WatchPy.object([("request", wrapped)])
        var request = URLRequest(url: url)
        request.httpMethod = WatchHTTPMethod.post.rawValue
        request.httpBody = Data(requestBody.utf8)
        request.timeoutInterval = 30
        request.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        request.setValue("android-\(UUID().uuidString)", forHTTPHeaderField: "X-Request-id")
        request.setValue("okhttp/4.9.1", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw WatchAPIError.invalidResponse }
        guard (200..<300).contains(http.statusCode) else { throw WatchAPIError.httpStatus(http.statusCode) }
        return data
    }
}
