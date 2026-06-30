import Foundation

public struct UsageWindow: Equatable, Sendable {
    public let usedPercent: Int
    public let windowMinutes: Int
    public let resetDate: Date

    public init(usedPercent: Int, windowMinutes: Int, resetDate: Date) {
        self.usedPercent = usedPercent
        self.windowMinutes = windowMinutes
        self.resetDate = resetDate
    }

    public var remainingPercent: Int {
        max(0, min(100, 100 - usedPercent))
    }
}

public struct UsageSnapshot: Equatable, Sendable {
    public let primary: UsageWindow
    public let secondary: UsageWindow
    public let fetchedAt: Date

    public init(primary: UsageWindow, secondary: UsageWindow, fetchedAt: Date = Date()) {
        self.primary = primary
        self.secondary = secondary
        self.fetchedAt = fetchedAt
    }

    public static func decode(from data: Data, fetchedAt: Date = Date()) throws -> UsageSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let response = try decoder.decode(WhamUsageResponse.self, from: data)

        return UsageSnapshot(
            primary: UsageWindow(
                usedPercent: response.rateLimit.primaryWindow.usedPercent,
                windowMinutes: response.rateLimit.primaryWindow.windowMinutes,
                resetDate: response.rateLimit.primaryWindow.resetsAt
            ),
            secondary: UsageWindow(
                usedPercent: response.rateLimit.secondaryWindow.usedPercent,
                windowMinutes: response.rateLimit.secondaryWindow.windowMinutes,
                resetDate: response.rateLimit.secondaryWindow.resetsAt
            ),
            fetchedAt: fetchedAt
        )
    }
}

private struct WhamUsageResponse: Decodable {
    let rateLimit: RateLimit

    enum CodingKeys: String, CodingKey {
        case rateLimit = "rate_limit"
    }
}

private struct RateLimit: Decodable {
    let primaryWindow: RateLimitWindow
    let secondaryWindow: RateLimitWindow

    enum CodingKeys: String, CodingKey {
        case primaryWindow = "primary_window"
        case secondaryWindow = "secondary_window"
    }
}

private struct RateLimitWindow: Decodable {
    let usedPercent: Int
    let windowMinutes: Int
    let resetsAt: Date

    enum CodingKeys: String, CodingKey {
        case usedPercent = "used_percent"
        case windowMinutes = "window_minutes"
        case resetsAt = "resets_at"
    }
}
