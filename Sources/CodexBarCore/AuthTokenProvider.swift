import Foundation

public enum AuthTokenError: Error, Equatable, LocalizedError {
    case fileNotFound(URL)
    case unreadableFile(URL)
    case invalidJSON
    case missingAccessToken

    public var errorDescription: String? {
        switch self {
        case .fileNotFound(let url):
            return "Auth file not found: \(url.path)"
        case .unreadableFile(let url):
            return "Auth file is unreadable: \(url.path)"
        case .invalidJSON:
            return "Auth file is not valid JSON."
        case .missingAccessToken:
            return "Auth file does not contain an access token."
        }
    }
}

public struct AuthTokenProvider: Sendable {
    public let authFileURL: URL

    public init(authFileURL: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".codex/auth.json")) {
        self.authFileURL = authFileURL
    }

    public func token() throws -> String {
        guard FileManager.default.fileExists(atPath: authFileURL.path) else {
            throw AuthTokenError.fileNotFound(authFileURL)
        }

        guard let data = try? Data(contentsOf: authFileURL) else {
            throw AuthTokenError.unreadableFile(authFileURL)
        }

        return try Self.extractToken(from: data)
    }

    public static func extractToken(from data: Data) throws -> String {
        guard let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AuthTokenError.invalidJSON
        }

        if let token = object["access_token"] as? String, !token.isEmpty {
            return token
        }

        if let tokens = object["tokens"] as? [String: Any],
           let token = tokens["access_token"] as? String,
           !token.isEmpty {
            return token
        }

        throw AuthTokenError.missingAccessToken
    }
}
