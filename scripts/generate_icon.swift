#!/usr/bin/env swift
// Renders the CodexBar "Agent Loop" app icon at 1024x1024 to a PNG.
// Usage: generate_icon.swift <output.png>
import AppKit
import Foundation

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: generate_icon.swift <output.png>\n".data(using: .utf8)!)
    exit(64)
}
let output = CommandLine.arguments[1]
let pixels = 1024

let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: pixels,
    pixelsHigh: pixels,
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!
rep.size = NSSize(width: pixels, height: pixels)

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

let bounds = NSRect(x: 0, y: 0, width: pixels, height: pixels)

// Opaque dark background (the OS applies the squircle mask to the full square).
NSColor(srgbRed: 0.058, green: 0.066, blue: 0.082, alpha: 1).setFill()
NSBezierPath(rect: bounds).fill()

// Mark sits in the macOS icon safe area (~62% of the square, centered).
let side = CGFloat(pixels) * 0.62
let origin = (CGFloat(pixels) - side) / 2
let markRect = NSRect(x: origin, y: origin, width: side, height: side)

let mark = NSColor.white
let lineWidth = side * 0.085

// Rounded-square outline.
let outline = NSBezierPath(
    roundedRect: markRect.insetBy(dx: lineWidth / 2, dy: lineWidth / 2),
    xRadius: side * 0.2,
    yRadius: side * 0.2
)
outline.lineWidth = lineWidth
mark.setStroke()
outline.stroke()

// Open ring with gap at bottom-left (225°), cartesian polyline — matches the
// menu bar item's gap direction.
let ringInset = side * 0.24
let ringRect = markRect.insetBy(dx: ringInset, dy: ringInset)
let center = NSPoint(x: ringRect.midX, y: ringRect.midY)
let radius = ringRect.width / 2

let gapCenterDeg: CGFloat = 225
let gapHalfDeg: CGFloat = 48
let startDeg = gapCenterDeg + gapHalfDeg
let endDeg = gapCenterDeg - gapHalfDeg + 360
let steps = 160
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

NSGraphicsContext.restoreGraphicsState()

let png = rep.representation(using: .png, properties: [:])!
try! png.write(to: URL(fileURLWithPath: output))
