import Foundation
import Testing
@testable import CodexBarCore

@Test func formatsRequestedMenuRowsInLocalCalendar() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 8 * 3600)!
    let date = Date(timeIntervalSince1970: 1_782_911_280)
    let weeklyReset = calendar.date(from: DateComponents(year: 2026, month: 7, day: 7, hour: 0, minute: 0))!
    let snapshot = UsageSnapshot(
        primary: UsageWindow(usedPercent: 3, windowMinutes: 300, resetDate: date),
        secondary: UsageWindow(usedPercent: 49, windowMinutes: 10080, resetDate: weeklyReset),
        fetchedAt: date
    )
    let formatter = UsageFormatter(calendar: calendar, timeZone: calendar.timeZone)

    let rows = formatter.menuRows(for: snapshot)

    #expect(rows.primary == "97%, 21:08")
    #expect(rows.secondary == "51%, 7/7")
}

@Test func formatsUnavailableRows() {
    #expect(UsageFormatter.unavailableRows.primary == "--%, --:--")
    #expect(UsageFormatter.unavailableRows.secondary == "--%, --/--")
}

@Test func formatsGaugeRowsFromUsedAndRemainingPercentages() {
    let snapshot = UsageSnapshot(
        primary: UsageWindow(usedPercent: 48, windowMinutes: 300, resetDate: Date(timeIntervalSince1970: 0)),
        secondary: UsageWindow(usedPercent: 58, windowMinutes: 10080, resetDate: Date(timeIntervalSince1970: 0)),
        fetchedAt: Date(timeIntervalSince1970: 0)
    )
    let formatter = UsageFormatter()

    let rows = formatter.gaugeRows(for: snapshot)

    #expect(rows.primary.label == "5h")
    #expect(rows.primary.remainingPercent == 52)
    #expect(rows.primary.activeSegments == 2)
    #expect(rows.secondary.label == "7d")
    #expect(rows.secondary.remainingPercent == 42)
    #expect(rows.secondary.activeSegments == 3)
}

@Test func unavailableGaugeRowsUseZeroSegmentsAndUnknownPercentages() {
    #expect(UsageFormatter.unavailableGaugeRows.primary.label == "5h")
    #expect(UsageFormatter.unavailableGaugeRows.primary.remainingText == "--%")
    #expect(UsageFormatter.unavailableGaugeRows.primary.activeSegments == 0)
    #expect(UsageFormatter.unavailableGaugeRows.secondary.label == "7d")
    #expect(UsageFormatter.unavailableGaugeRows.secondary.remainingText == "--%")
    #expect(UsageFormatter.unavailableGaugeRows.secondary.activeSegments == 0)
}
