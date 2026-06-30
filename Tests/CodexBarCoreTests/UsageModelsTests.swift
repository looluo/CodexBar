import Foundation
import Testing
@testable import CodexBarCore

@Test func decodesPrimaryAndSecondaryRateLimitWindows() throws {
    let json = """
    {
      "rate_limit": {
        "primary_window": {
          "used_percent": 3,
          "window_minutes": 300,
          "resets_at": "2026-07-01T13:08:00Z"
        },
        "secondary_window": {
          "used_percent": 49,
          "window_minutes": 10080,
          "resets_at": "2026-07-07T00:00:00Z"
        }
      }
    }
    """.data(using: .utf8)!

    let snapshot = try UsageSnapshot.decode(from: json)
    let dateFormatter = ISO8601DateFormatter()

    #expect(snapshot.primary.usedPercent == 3)
    #expect(snapshot.primary.remainingPercent == 97)
    #expect(snapshot.primary.windowMinutes == 300)
    #expect(snapshot.primary.resetDate == dateFormatter.date(from: "2026-07-01T13:08:00Z")!)
    #expect(snapshot.secondary.usedPercent == 49)
    #expect(snapshot.secondary.remainingPercent == 51)
    #expect(snapshot.secondary.windowMinutes == 10080)
    #expect(snapshot.secondary.resetDate == dateFormatter.date(from: "2026-07-07T00:00:00Z")!)
}

@Test func clampsRemainingPercentToValidRange() {
    let window = UsageWindow(usedPercent: 145, windowMinutes: 300, resetDate: Date(timeIntervalSince1970: 0))

    #expect(window.remainingPercent == 0)
}
