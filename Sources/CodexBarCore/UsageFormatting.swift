import Foundation

public struct UsageMenuRows: Equatable, Sendable {
    public let primary: String
    public let secondary: String
}

public struct UsageFormatter: Sendable {
    public static let unavailableRows = UsageMenuRows(primary: "--%, --:--", secondary: "--%, --/--")

    private let calendar: Calendar
    private let timeZone: TimeZone

    public init(calendar: Calendar = .current, timeZone: TimeZone = .current) {
        var adjustedCalendar = calendar
        adjustedCalendar.timeZone = timeZone
        self.calendar = adjustedCalendar
        self.timeZone = timeZone
    }

    public func menuRows(for snapshot: UsageSnapshot) -> UsageMenuRows {
        UsageMenuRows(
            primary: "\(snapshot.primary.remainingPercent)%, \(timeString(from: snapshot.primary.resetDate))",
            secondary: "\(snapshot.secondary.remainingPercent)%, \(dateString(from: snapshot.secondary.resetDate))"
        )
    }

    private func timeString(from date: Date) -> String {
        let components = calendar.dateComponents(in: timeZone, from: date)
        let hour = components.hour ?? 0
        let minute = components.minute ?? 0
        return String(format: "%02d:%02d", hour, minute)
    }

    private func dateString(from date: Date) -> String {
        let components = calendar.dateComponents(in: timeZone, from: date)
        let month = components.month ?? 1
        let day = components.day ?? 1
        return "\(month)/\(day)"
    }
}
