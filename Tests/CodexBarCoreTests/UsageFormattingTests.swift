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
