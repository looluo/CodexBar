import Foundation
import Testing
@testable import CodexBarCore

@Test func decodesPrimaryAndSecondaryRateLimitWindows() throws {
    let json = """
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

@Test func decodesRealisticResponseAndIgnoresExtraFields() throws {
    // A redacted slice of the live wham/usage response shape: window durations are in
    // seconds, reset_at is a Unix timestamp (seconds), and the payload carries many
    // fields the app does not use (which must be ignored, not rejected).
    let json = """
    {
      "user_id": "user-redacted",
      "plan_type": "plus",
      "rate_limit": {
        "allowed": false,
        "limit_reached": true,
        "primary_window": {
          "used_percent": 100,
          "limit_window_seconds": 18000,
          "reset_after_seconds": 5243,
          "reset_at": 1782840727
        },
        "secondary_window": {
          "used_percent": 32,
          "limit_window_seconds": 604800,
          "reset_after_seconds": 572622,
          "reset_at": 1783408106
        }
      },
      "credits": { "has_credits": false }
    }
    """.data(using: .utf8)!

    let snapshot = try UsageSnapshot.decode(from: json)

    #expect(snapshot.primary.usedPercent == 100)
    #expect(snapshot.primary.remainingPercent == 0)
    #expect(snapshot.primary.windowMinutes == 300)
    #expect(snapshot.primary.resetDate == Date(timeIntervalSince1970: 1_782_840_727))
    #expect(snapshot.secondary.usedPercent == 32)
    #expect(snapshot.secondary.remainingPercent == 68)
    #expect(snapshot.secondary.windowMinutes == 10080)
    #expect(snapshot.secondary.resetDate == Date(timeIntervalSince1970: 1_783_408_106))
}

@Test func clampsRemainingPercentToValidRange() {
    let window = UsageWindow(usedPercent: 145, windowMinutes: 300, resetDate: Date(timeIntervalSince1970: 0))

    #expect(window.remainingPercent == 0)
}
