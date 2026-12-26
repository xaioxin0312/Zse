import Foundation

struct CloudHTTPPayload {
    let data: Data
    let response: HTTPURLResponse
}

enum CloudNetworkError: Error, LocalizedError {
    case endpointNotConfigured
    case invalidURL
    case nonHTTPS
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .endpointNotConfigured: return "云端接口配置待补充（待真机实测回填）"
        case .invalidURL: return "云端 URL 配置无效"
        case .nonHTTPS: return "云端传输只允许 HTTPS"
        case .invalidResponse: return "云端响应格式无效"
        case .httpStatus(let code): return "云端请求失败（HTTP \(code)）"
        }
    }
}

/// Transport only: no endpoint, request field, auth header or token value is embedded here.
final class CloudNetworkClient {
    private let baseURL: URL?
    private let session: URLSession

    init(baseURL: URL?, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func send(
        relativePath: String,
        method: String,
        body: Data? = nil,
        headers: [String: String] = [:]
    ) async throws -> CloudHTTPPayload {
        guard let baseURL, !relativePath.isEmpty else { throw CloudNetworkError.endpointNotConfigured }
        guard baseURL.scheme?.lowercased() == "https" else { throw CloudNetworkError.nonHTTPS }
        guard let url = URL(string: relativePath, relativeTo: baseURL)?.absoluteURL else { throw CloudNetworkError.invalidURL }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.httpBody = body
        request.timeoutInterval = 30
        request.cachePolicy = .reloadIgnoringLocalCacheData
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw CloudNetworkError.invalidResponse }
        return CloudHTTPPayload(data: data, response: http)
    }
}
