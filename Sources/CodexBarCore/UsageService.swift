import Foundation

public protocol UsageTokenProviding: Sendable {
    func token() throws -> String
}

extension AuthTokenProvider: UsageTokenProviding {}

public protocol UsageTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: UsageTransport {}

public enum UsageServiceError: Error, Equatable, LocalizedError {
    case invalidResponse
    case httpStatus(Int)

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Usage endpoint returned an invalid response."
        case .httpStatus(let status):
            return "Usage endpoint returned HTTP \(status)."
        }
    }
}

public struct UsageService: Sendable {
    private static let usageURL = URL(string: "https://chatgpt.com/backend-api/wham/usage")!

    private let tokenProvider: UsageTokenProviding
    private let transport: UsageTransport

    public init(
        tokenProvider: UsageTokenProviding = AuthTokenProvider(),
        transport: UsageTransport = URLSession.shared
    ) {
        self.tokenProvider = tokenProvider
        self.transport = transport
    }

    public static func makeRequest(token: String) -> URLRequest {
        var request = URLRequest(url: usageURL)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    public func fetchUsage() async throws -> UsageSnapshot {
        let token = try tokenProvider.token()
        let request = Self.makeRequest(token: token)
        let (data, response) = try await transport.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw UsageServiceError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            throw UsageServiceError.httpStatus(httpResponse.statusCode)
        }

        return try UsageSnapshot.decode(from: data)
    }
}
