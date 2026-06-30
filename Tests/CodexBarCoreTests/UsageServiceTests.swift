import Foundation
import Testing
@testable import CodexBarCore

@Test func createsAuthorizedUsageRequest() throws {
    let request = UsageService.makeRequest(token: "abc123")

    #expect(request.url?.absoluteString == "https://chatgpt.com/backend-api/wham/usage")
    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer abc123")
    #expect(request.value(forHTTPHeaderField: "Accept") == "application/json")
}

@Test func rejectsNonHTTPResponse() async {
    let transport = StubUsageTransport(data: Data(), response: URLResponse(), error: nil)
    let service = UsageService(tokenProvider: StaticTokenProvider(token: "abc"), transport: transport)

    await #expect(throws: UsageServiceError.invalidResponse) {
        _ = try await service.fetchUsage()
    }
}

@Test func decodesSuccessfulResponse() async throws {
    let body = """
    {
      "rate_limit": {
        "primary_window": {
          "used_percent": 3,
          "limit_window_seconds": 18000,
          "reset_at": 1782911280
        },
        "secondary_window": {
          "used_percent": 49,
          "limit_window_seconds": 604800,
          "reset_at": 1783382400
        }
      }
    }
    """.data(using: .utf8)!
    let response = HTTPURLResponse(
        url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!,
        statusCode: 200,
        httpVersion: nil,
        headerFields: nil
    )!
    let transport = StubUsageTransport(data: body, response: response, error: nil)
    let service = UsageService(tokenProvider: StaticTokenProvider(token: "abc"), transport: transport)

    let snapshot = try await service.fetchUsage()

    #expect(snapshot.primary.remainingPercent == 97)
    #expect(snapshot.secondary.remainingPercent == 51)
}

private struct StaticTokenProvider: UsageTokenProviding {
    private let storedToken: String

    init(token: String) {
        self.storedToken = token
    }

    func token() throws -> String {
        storedToken
    }
}

private struct StubUsageTransport: UsageTransport {
    let data: Data
    let response: URLResponse
    let error: Error?

    func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        if let error {
            throw error
        }
        return (data, response)
    }
}
