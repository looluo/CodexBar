import AppKit
import CodexBarCore

/// Owns the menu bar item: a custom status-item label (Agent Loop icon plus two
/// usage rows) drawn as a single image, and a native `NSMenu` dropdown.
///
/// SwiftUI `MenuBarExtra` cannot render a multi-row custom label together with a
/// native menu, so this controller uses AppKit's `NSStatusItem` directly, which
/// the design spec anticipated ("AppKit used where SwiftUI does not expose enough
/// menu bar control").
@MainActor
final class MenuBarController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private enum DisplayStyle: String, CaseIterable {
        case text
        case gauge

        var title: String {
            switch self {
            case .text: return "Text"
            case .gauge: return "Gauge"
            }
        }
    }

    private static let displayStyleDefaultsKey = "displayStyle"

    private var statusItem: NSStatusItem!
    private let store = UsageStore()
    private let formatter = UsageFormatter()
    private var refreshTask: Task<Void, Never>?
    private var displayStyle: DisplayStyle {
        get {
            let rawValue = UserDefaults.standard.string(forKey: Self.displayStyleDefaultsKey)
            return rawValue.flatMap(DisplayStyle.init(rawValue:)) ?? .text
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: Self.displayStyleDefaultsKey)
        }
    }

    // MARK: NSApplicationDelegate

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.behavior = []

        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        updateLabel()

        refreshTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.runRefresh()
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                if Task.isCancelled { break }
                await self.runRefresh()
            }
        }
    }

    // MARK: Refresh

    @MainActor
    private func runRefresh() async {
        await store.refresh()
        updateLabel()
    }

    @objc private func refreshNow() {
        Task { @MainActor [weak self] in
            guard let self else { return }
            await self.store.refresh()
            self.updateLabel()
        }
    }

    @objc private func setTextDisplayStyle() {
        setDisplayStyle(.text)
    }

    @objc private func setGaugeDisplayStyle() {
        setDisplayStyle(.gauge)
    }

    private func setDisplayStyle(_ style: DisplayStyle) {
        displayStyle = style
        updateLabel()
    }

    private func updateLabel() {
        switch displayStyle {
        case .text:
            let rows: UsageMenuRows
            if let snapshot = store.state.snapshot {
                rows = formatter.menuRows(for: snapshot)
            } else {
                rows = UsageFormatter.unavailableRows
            }
            statusItem.button?.image = Self.textLabelImage(rows: rows)
        case .gauge:
            let rows: UsageGaugeRows
            if let snapshot = store.state.snapshot {
                rows = formatter.gaugeRows(for: snapshot)
            } else {
                rows = UsageFormatter.unavailableGaugeRows
            }
            statusItem.button?.image = Self.gaugeLabelImage(rows: rows)
        }
        statusItem.button?.imagePosition = .imageOnly
    }

    // MARK: NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let refreshItem = NSMenuItem(title: "Refresh", action: #selector(refreshNow), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        let displayMenu = NSMenu()
        for style in DisplayStyle.allCases {
            let item = NSMenuItem(title: style.title, action: selector(for: style), keyEquivalent: "")
            item.target = self
            item.state = displayStyle == style ? .on : .off
            displayMenu.addItem(item)
        }
        let displayItem = NSMenuItem(title: "Display Style", action: nil, keyEquivalent: "")
        displayItem.submenu = displayMenu
        menu.addItem(displayItem)

        menu.addItem(.separator())

        if let snapshot = store.state.snapshot {
            let updated = NSMenuItem(
                title: "Last updated: \(snapshot.fetchedAt.formatted(date: .omitted, time: .shortened))",
                action: nil,
                keyEquivalent: ""
            )
            updated.isEnabled = false
            menu.addItem(updated)

            if store.state.isStale {
                let stale = NSMenuItem(title: "Showing last successful refresh", action: nil, keyEquivalent: "")
                stale.isEnabled = false
                menu.addItem(stale)
            }
        } else {
            let none = NSMenuItem(title: "No usage data loaded", action: nil, keyEquivalent: "")
            none.isEnabled = false
            menu.addItem(none)
        }

        if let message = store.state.errorMessage, !message.isEmpty {
            menu.addItem(.separator())
            let errorItem = NSMenuItem(title: message, action: nil, keyEquivalent: "")
            errorItem.isEnabled = false
            menu.addItem(errorItem)
        }

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "Quit CodexBar",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        menu.addItem(quitItem)
    }

    private func selector(for style: DisplayStyle) -> Selector {
        switch style {
        case .text: return #selector(setTextDisplayStyle)
        case .gauge: return #selector(setGaugeDisplayStyle)
        }
    }

    // MARK: Label images (icon + two rows)

    private static func textLabelImage(rows: UsageMenuRows) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let foregroundColor = menuBarForegroundColor()
        let leftAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: foregroundColor
        ]
        let rightStyle = NSMutableParagraphStyle()
        rightStyle.alignment = .right
        let rightAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: foregroundColor,
            .paragraphStyle: rightStyle
        ]

        // Split each row into "NN%" + ", rest" so the percentage can be right-aligned
        // and the '%' of both rows lines up vertically.
        let primaryParts = splitRow(rows.primary)
        let secondaryParts = splitRow(rows.secondary)
        let primaryPercent = NSAttributedString(string: primaryParts.percent, attributes: rightAttributes)
        let secondaryPercent = NSAttributedString(string: secondaryParts.percent, attributes: rightAttributes)
        let primaryRest = NSAttributedString(string: primaryParts.rest, attributes: leftAttributes)
        let secondaryRest = NSAttributedString(string: secondaryParts.rest, attributes: leftAttributes)

        let percentWidth = ceil(max(primaryPercent.size().width, secondaryPercent.size().width))
        let restWidth = ceil(max(primaryRest.size().width, secondaryRest.size().width))
        let textWidth = percentWidth + restWidth
        let lineHeight = ceil(max(primaryPercent.size().height, secondaryPercent.size().height))
        let textGap: CGFloat = 1
        let textBlockHeight = lineHeight * 2 + textGap

        let barThickness = NSStatusBar.system.thickness
        let iconSize = round(min(14, barThickness - 8))
        let leadingPadding: CGFloat = 5
        let iconTextGap: CGFloat = 5
        let trailingPadding: CGFloat = 6
        let width = leadingPadding + iconSize + iconTextGap + textWidth + trailingPadding
        let height = barThickness

        let image = drawLabelImage(width: width, height: height) {
            let iconY = round((height - iconSize) / 2)
            let iconRect = NSRect(x: leadingPadding, y: iconY, width: iconSize, height: iconSize)
            drawAgentLoopIcon(in: iconRect, color: foregroundColor)

            let textX = leadingPadding + iconSize + iconTextGap
            let textBlockY = round((height - textBlockHeight) / 2)
            let percentRectX = textX
            let restRectX = textX + percentWidth
            let primaryPercentRect = NSRect(x: percentRectX, y: textBlockY + lineHeight + textGap, width: percentWidth, height: lineHeight)
            let secondaryPercentRect = NSRect(x: percentRectX, y: textBlockY, width: percentWidth, height: lineHeight)
            let primaryRestRect = NSRect(x: restRectX, y: textBlockY + lineHeight + textGap, width: restWidth, height: lineHeight)
            let secondaryRestRect = NSRect(x: restRectX, y: textBlockY, width: restWidth, height: lineHeight)
            primaryPercent.draw(in: primaryPercentRect)
            secondaryPercent.draw(in: secondaryPercentRect)
            primaryRest.draw(in: primaryRestRect)
            secondaryRest.draw(in: secondaryRestRect)
        }
        image.isTemplate = false
        return image
    }

    private static func gaugeLabelImage(rows: UsageGaugeRows) -> NSImage {
        let foregroundColor = menuBarForegroundColor()
        let labelFont = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let percentFont = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let labelAttributes: [NSAttributedString.Key: Any] = [
            .font: labelFont,
            .foregroundColor: foregroundColor
        ]
        let percentStyle = NSMutableParagraphStyle()
        percentStyle.alignment = .right
        let percentAttributes: [NSAttributedString.Key: Any] = [
            .font: percentFont,
            .foregroundColor: foregroundColor,
            .paragraphStyle: percentStyle
        ]

        let primaryLabel = NSAttributedString(string: rows.primary.label, attributes: labelAttributes)
        let secondaryLabel = NSAttributedString(string: rows.secondary.label, attributes: labelAttributes)
        let primaryPercent = NSAttributedString(string: rows.primary.remainingText, attributes: percentAttributes)
        let secondaryPercent = NSAttributedString(string: rows.secondary.remainingText, attributes: percentAttributes)

        let labelWidth = ceil(max(primaryLabel.size().width, secondaryLabel.size().width))
        let percentWidth = ceil(max(primaryPercent.size().width, secondaryPercent.size().width))
        let lineHeight = ceil(max(primaryLabel.size().height, primaryPercent.size().height))
        let textGap: CGFloat = 1
        let rowBlockHeight = lineHeight * 2 + textGap
        let segmentWidth: CGFloat = 3
        let segmentHeight: CGFloat = 8
        let segmentGap: CGFloat = 2
        let segmentCount = 5
        let segmentsWidth = CGFloat(segmentCount) * segmentWidth + CGFloat(segmentCount - 1) * segmentGap

        let barThickness = NSStatusBar.system.thickness
        let iconSize = round(min(14, barThickness - 8))
        let leadingPadding: CGFloat = 5
        let iconTextGap: CGFloat = 5
        let labelSegmentGap: CGFloat = 6
        let segmentPercentGap: CGFloat = 6
        let trailingPadding: CGFloat = 6
        let width = leadingPadding + iconSize + iconTextGap + labelWidth + labelSegmentGap + segmentsWidth + segmentPercentGap + percentWidth + trailingPadding
        let height = barThickness

        let image = drawLabelImage(width: width, height: height) {
            let iconY = round((height - iconSize) / 2)
            let iconRect = NSRect(x: leadingPadding, y: iconY, width: iconSize, height: iconSize)
            drawAgentLoopIcon(in: iconRect, color: foregroundColor)

            let blockY = round((height - rowBlockHeight) / 2)
            let labelX = leadingPadding + iconSize + iconTextGap
            let segmentsX = labelX + labelWidth + labelSegmentGap
            let percentX = segmentsX + segmentsWidth + segmentPercentGap
            let primaryY = blockY + lineHeight + textGap
            let secondaryY = blockY

            primaryLabel.draw(in: NSRect(x: labelX, y: primaryY, width: labelWidth, height: lineHeight))
            secondaryLabel.draw(in: NSRect(x: labelX, y: secondaryY, width: labelWidth, height: lineHeight))
            drawSegments(activeCount: rows.primary.activeSegments, x: segmentsX, centerY: primaryY + lineHeight / 2, segmentWidth: segmentWidth, segmentHeight: segmentHeight, segmentGap: segmentGap, foregroundColor: foregroundColor)
            drawSegments(activeCount: rows.secondary.activeSegments, x: segmentsX, centerY: secondaryY + lineHeight / 2, segmentWidth: segmentWidth, segmentHeight: segmentHeight, segmentGap: segmentGap, foregroundColor: foregroundColor)
            primaryPercent.draw(in: NSRect(x: percentX, y: primaryY, width: percentWidth, height: lineHeight))
            secondaryPercent.draw(in: NSRect(x: percentX, y: secondaryY, width: percentWidth, height: lineHeight))
        }
        image.isTemplate = false
        return image
    }

    private static func drawLabelImage(width: CGFloat, height: CGFloat, draw: () -> Void) -> NSImage {
        let scale: CGFloat = 2
        let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: Int(width * scale),
            pixelsHigh: Int(height * scale),
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: 0,
            bitsPerPixel: 0
        )!
        rep.size = NSSize(width: width, height: height)

        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSColor.clear.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()
        draw()
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: NSSize(width: width, height: height))
        image.addRepresentation(rep)
        return image
    }

    /// Splits a menu row like "97%, 21:08" into ("97%", ", 21:08") so the percentage
    /// can be right-aligned independently of the remainder.
    private static func splitRow(_ row: String) -> (percent: String, rest: String) {
        if let range = row.range(of: ", ") {
            return (String(row[..<range.lowerBound]), String(row[range.lowerBound...]))
        }
        return (row, "")
    }

    private static func drawSegments(
        activeCount: Int,
        x: CGFloat,
        centerY: CGFloat,
        segmentWidth: CGFloat,
        segmentHeight: CGFloat,
        segmentGap: CGFloat,
        foregroundColor: NSColor
    ) {
        let activeColor = NSColor.systemOrange
        let inactiveColor = foregroundColor.withAlphaComponent(0.22)
        for index in 0..<5 {
            let rect = NSRect(
                x: x + CGFloat(index) * (segmentWidth + segmentGap),
                y: round(centerY - segmentHeight / 2),
                width: segmentWidth,
                height: segmentHeight
            )
            (index < activeCount ? activeColor : inactiveColor).setFill()
            NSBezierPath(roundedRect: rect, xRadius: segmentWidth / 2, yRadius: segmentWidth / 2).fill()
        }
    }

    private static func drawAgentLoopIcon(in rect: NSRect, color: NSColor) {
        let lineWidth: CGFloat = 1.4
        color.setStroke()

        let inset = lineWidth / 2
        let outline = NSBezierPath(roundedRect: rect.insetBy(dx: inset, dy: inset), xRadius: 3, yRadius: 3)
        outline.lineWidth = lineWidth
        outline.stroke()

        let arcInset = rect.width * 0.26
        let arcRect = rect.insetBy(dx: arcInset, dy: arcInset)
        let center = NSPoint(x: arcRect.midX, y: arcRect.midY)
        let radius = arcRect.width / 2
        let gapCenterDeg: CGFloat = 225
        let gapHalfDeg: CGFloat = 48
        let startDeg = gapCenterDeg + gapHalfDeg
        let endDeg = gapCenterDeg - gapHalfDeg + 360
        let steps = 56
        let ring = NSBezierPath()
        for i in 0...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let deg = startDeg + t * (endDeg - startDeg)
            let rad = deg * .pi / 180
            let point = NSPoint(x: center.x + radius * cos(rad), y: center.y + radius * sin(rad))
            if i == 0 { ring.move(to: point) } else { ring.line(to: point) }
        }
        ring.lineWidth = lineWidth
        ring.lineCapStyle = .round
        ring.stroke()
    }

    private static func menuBarForegroundColor() -> NSColor {
        let appearance = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua])
        return appearance == .darkAqua ? .white : .black
    }
}
