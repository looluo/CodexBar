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
        decoder.dateDecodingStrategy = .secondsSince1970
        let response = try decoder.decode(WhamUsageResponse.self, from: data)

        return UsageSnapshot(
            primary: response.rateLimit.primaryWindow.usageWindow(),
            secondary: response.rateLimit.secondaryWindow.usageWindow(),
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
    let limitWindowSeconds: Int
    let resetAt: Date

    enum CodingKeys: String, CodingKey {
        case usedPercent = "used_percent"
        case limitWindowSeconds = "limit_window_seconds"
        case resetAt = "reset_at"
    }

    func usageWindow() -> UsageWindow {
        UsageWindow(
            usedPercent: usedPercent,
            windowMinutes: limitWindowSeconds / 60,
            resetDate: resetAt
        )
    }
}
