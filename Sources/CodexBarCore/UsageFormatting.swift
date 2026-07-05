import Foundation

public struct UsageMenuRows: Equatable, Sendable {
    public let primary: String
    public let secondary: String
}

public struct UsageGaugeRows: Equatable, Sendable {
    public let primary: UsageGaugeRow
    public let secondary: UsageGaugeRow
}

public struct UsageGaugeRow: Equatable, Sendable {
    public let label: String
    public let remainingPercent: Int?
    public let activeSegments: Int

    public var remainingText: String {
        if let remainingPercent {
            return "\(remainingPercent)%"
        }
        return "--%"
    }
}

public struct UsageFormatter: Sendable {
    public static let unavailableRows = UsageMenuRows(primary: "--%, --:--", secondary: "--%, --/--")
    public static let unavailableGaugeRows = UsageGaugeRows(
        primary: UsageGaugeRow(label: "5h", remainingPercent: nil, activeSegments: 0),
        secondary: UsageGaugeRow(label: "7d", remainingPercent: nil, activeSegments: 0)
    )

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

    public func gaugeRows(for snapshot: UsageSnapshot) -> UsageGaugeRows {
        UsageGaugeRows(
            primary: UsageGaugeRow(
                label: "5h",
                remainingPercent: snapshot.primary.remainingPercent,
                activeSegments: activeSegments(forRemainingPercent: snapshot.primary.remainingPercent)
            ),
            secondary: UsageGaugeRow(
                label: "7d",
                remainingPercent: snapshot.secondary.remainingPercent,
                activeSegments: activeSegments(forRemainingPercent: snapshot.secondary.remainingPercent)
            )
        )
    }

    private func activeSegments(forRemainingPercent remainingPercent: Int) -> Int {
        max(0, min(5, Int((Double(remainingPercent) / 20.0).rounded())))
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
