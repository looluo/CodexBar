import AppKit
import CodexBarCore

/// Owns the menu bar item: a custom status-item label (Agent Loop icon plus two
/// usage rows) drawn as a single template image, and a native `NSMenu` dropdown.
///
/// SwiftUI `MenuBarExtra` cannot render a multi-row custom label together with a
/// native menu, so this controller uses AppKit's `NSStatusItem` directly, which
/// the design spec anticipated ("AppKit used where SwiftUI does not expose enough
/// menu bar control").
@MainActor
final class MenuBarController: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let store = UsageStore()
    private let formatter = UsageFormatter()
    private var refreshTask: Task<Void, Never>?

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

    private func updateLabel() {
        let rows: UsageMenuRows
        if let snapshot = store.state.snapshot {
            rows = formatter.menuRows(for: snapshot)
        } else {
            rows = UsageFormatter.unavailableRows
        }
        statusItem.button?.image = Self.labelImage(rows: rows)
        statusItem.button?.imagePosition = .imageOnly
    }

    // MARK: NSMenuDelegate

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let refreshItem = NSMenuItem(title: "Refresh", action: #selector(refreshNow), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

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

    // MARK: Label image (icon + two rows)

    private static func labelImage(rows: UsageMenuRows) -> NSImage {
        let font = NSFont.monospacedDigitSystemFont(ofSize: 9, weight: .semibold)
        let leftAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black
        ]
        let rightStyle = NSMutableParagraphStyle()
        rightStyle.alignment = .right
        let rightAttributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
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

        // Render at 2x for retina crispness.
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

        // Transparent background.
        NSColor.clear.setFill()
        NSBezierPath(rect: NSRect(x: 0, y: 0, width: width, height: height)).fill()

        // Icon, vertically centered.
        let iconY = round((height - iconSize) / 2)
        let iconRect = NSRect(x: leadingPadding, y: iconY, width: iconSize, height: iconSize)
        drawAgentLoopIcon(in: iconRect)

        // Two text rows, vertically centered as a block (primary above secondary).
        // Percentages are right-aligned so the '%' lines up; the remainder follows left-aligned.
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

        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: NSSize(width: width, height: height))
        image.addRepresentation(rep)
        image.isTemplate = true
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

    private static func drawAgentLoopIcon(in rect: NSRect) {
        let lineWidth: CGFloat = 1.4
        NSColor.black.setStroke()

        // Rounded square outline.
        let inset = lineWidth / 2
        let outline = NSBezierPath(roundedRect: rect.insetBy(dx: inset, dy: inset), xRadius: 3, yRadius: 3)
        outline.lineWidth = lineWidth
        outline.stroke()

        // Inner open-ring arc (suggests an agent loop).
        let arcInset = rect.width * 0.26
        let arcRect = rect.insetBy(dx: arcInset, dy: arcInset)
        let center = NSPoint(x: arcRect.midX, y: arcRect.midY)
        let radius = arcRect.width / 2
        // Inner open ring with its gap at the bottom-left (225° in standard
        // cartesian, y-up — the same orientation the text rows render in).
        // Drawn as a sampled polyline so the gap direction is pure math and not
        // at the mercy of NSBezierPath.appendArc's clockwise convention.
        let gapCenterDeg: CGFloat = 225
        let gapHalfDeg: CGFloat = 48
        let startDeg = gapCenterDeg + gapHalfDeg              // 273°
        let endDeg = gapCenterDeg - gapHalfDeg + 360          // 537° (wrap, long way around)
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
}
