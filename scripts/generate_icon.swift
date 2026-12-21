#!/usr/bin/env swift
import AppKit
import Foundation

guard CommandLine.arguments.count >= 2 else {
    fputs("Usage: generate_icon.swift <output-icns-path> [preview-png-path]\n", stderr)
    exit(1)
}

let icnsPath = CommandLine.arguments[1]
let previewPath = CommandLine.arguments.count >= 3 ? CommandLine.arguments[2] : nil

func renderIcon(pixelSize: Int) -> Data {
    let size = CGFloat(pixelSize)
    let scale = size / 1024.0

    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelSize,
        pixelsHigh: pixelSize,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    rep.size = NSSize(width: pixelSize, height: pixelSize)

    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = ctx
    let cg = ctx.cgContext
    cg.interpolationQuality = .high
    cg.setShouldAntialias(true)

    cg.clear(CGRect(x: 0, y: 0, width: size, height: size))
    cg.scaleBy(x: scale, y: scale)

    let inset: CGFloat = 100
    let cardRect = CGRect(x: inset, y: inset, width: 1024 - inset * 2, height: 1024 - inset * 2)
    let cornerRadius: CGFloat = 186
    let cardPath = NSBezierPath(roundedRect: cardRect, xRadius: cornerRadius, yRadius: cornerRadius)

    // Soft drop shadow
    cg.saveGState()
    cg.setShadow(offset: CGSize(width: 0, height: -18 * scale), blur: 34 * scale, color: NSColor.black.withAlphaComponent(0.42).cgColor)
    NSColor(calibratedRed: 0.07, green: 0.08, blue: 0.11, alpha: 1.0).setFill()
    cardPath.fill()
    cg.restoreGState()

    // Clip to rounded icon body
    cg.saveGState()
    cardPath.addClip()

    let bgColors = [
        NSColor(calibratedRed: 0.14, green: 0.16, blue: 0.22, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.05, green: 0.06, blue: 0.09, alpha: 1.0).cgColor
    ] as CFArray
    let bgGradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: bgColors, locations: [0.0, 1.0])!
    cg.drawLinearGradient(
        bgGradient,
        start: CGPoint(x: 512, y: cardRect.maxY),
        end: CGPoint(x: 512, y: cardRect.minY),
        options: []
    )

    // Top notch silhouette accent
    let notchW: CGFloat = 330
    let notchH: CGFloat = 68
    let notchRect = CGRect(x: (1024 - notchW) / 2, y: cardRect.maxY - notchH + 14, width: notchW, height: notchH)
    NSColor.black.withAlphaComponent(0.9).setFill()
    NSBezierPath(roundedRect: notchRect, xRadius: 30, yRadius: 30).fill()

    // Radial blue glow
    let glowColors = [
        NSColor(calibratedRed: 0.259, green: 0.522, blue: 0.957, alpha: 0.35).cgColor,
        NSColor(calibratedRed: 0.259, green: 0.522, blue: 0.957, alpha: 0.0).cgColor
    ] as CFArray
    let glowGradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: glowColors, locations: [0.0, 1.0])!
    let center = CGPoint(x: 512, y: 492)
    cg.drawRadialGradient(glowGradient, startCenter: center, startRadius: 20, endCenter: center, endRadius: 340, options: [])

    // Outer subtle border ring
    NSColor.white.withAlphaComponent(0.16).setStroke()
    cardPath.lineWidth = 8
    cardPath.stroke()

    // Google Blue circle
    let circleRadius: CGFloat = 215
    let circleRect = CGRect(
        x: center.x - circleRadius,
        y: center.y - circleRadius,
        width: circleRadius * 2,
        height: circleRadius * 2
    )
    let circlePath = NSBezierPath(ovalIn: circleRect)

    cg.saveGState()
    circlePath.addClip()
    let circleColors = [
        NSColor(calibratedRed: 0.36, green: 0.62, blue: 1.0, alpha: 1.0).cgColor,
        NSColor(calibratedRed: 0.18, green: 0.44, blue: 0.92, alpha: 1.0).cgColor
    ] as CFArray
    let circleGradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: circleColors, locations: [0.0, 1.0])!
    cg.drawLinearGradient(
        circleGradient,
        start: CGPoint(x: circleRect.minX, y: circleRect.maxY),
        end: CGPoint(x: circleRect.maxX, y: circleRect.minY),
        options: []
    )
    cg.restoreGState()

    // Crisp white checkmark
    let check = NSBezierPath()
    check.lineWidth = 48
    check.lineCapStyle = .round
    check.lineJoinStyle = .round
    check.move(to: CGPoint(x: center.x - 94, y: center.y + 4))
    check.line(to: CGPoint(x: center.x - 24, y: center.y - 68))
    check.line(to: CGPoint(x: center.x + 106, y: center.y + 72))
    NSColor.white.setStroke()
    check.stroke()

    // Gold star badge on top-right
    let starCenter = CGPoint(x: center.x + 148, y: center.y + 148)
    let starBgRect = CGRect(x: starCenter.x - 54, y: starCenter.y - 54, width: 108, height: 108)
    NSColor(calibratedRed: 0.08, green: 0.09, blue: 0.13, alpha: 1.0).setFill()
    NSBezierPath(ovalIn: starBgRect).fill()

    let star = NSBezierPath()
    let angleStep = CGFloat.pi / 5.0
    for i in 0..<10 {
        let r: CGFloat = (i % 2 == 0) ? 34 : 15
        let angle = CGFloat(i) * angleStep + CGFloat.pi / 2
        let pt = CGPoint(x: starCenter.x + cos(angle) * r, y: starCenter.y + sin(angle) * r)
        if i == 0 { star.move(to: pt) } else { star.line(to: pt) }
    }
    star.close()
    NSColor(calibratedRed: 0.984, green: 0.737, blue: 0.016, alpha: 1.0).setFill()
    star.fill()

    cg.restoreGState()
    NSGraphicsContext.restoreGraphicsState()

    return rep.representation(using: .png, properties: [:])!
}

func appendUInt32BE(_ data: inout Data, _ value: UInt32) {
    var big = value.bigEndian
    withUnsafeBytes(of: &big) { data.append(contentsOf: $0) }
}

// Render PNGs once per unique resolution
var rendered: [Int: Data] = [:]
for px in [16, 32, 64, 128, 256, 512, 1024] {
    rendered[px] = renderIcon(pixelSize: px)
}

if let previewPath, let png1024 = rendered[1024] {
    try png1024.write(to: URL(fileURLWithPath: previewPath))
}

// Assemble standard Apple ICNS container with PNG chunks
let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("ic11", 32),
    ("ic12", 64),
    ("ic07", 128),
    ("ic13", 256),
    ("ic08", 256),
    ("ic14", 512),
    ("ic09", 512),
    ("ic10", 1024),
]

var body = Data()
for (ostype, px) in chunks {
    guard let png = rendered[px] else { continue }
    body.append(contentsOf: ostype.utf8)
    appendUInt32BE(&body, UInt32(8 + png.count))
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
appendUInt32BE(&icns, UInt32(8 + body.count))
icns.append(body)

let outputURL = URL(fileURLWithPath: icnsPath)
try FileManager.default.createDirectory(at: outputURL.deletingLastPathComponent(), withIntermediateDirectories: true)
try icns.write(to: outputURL)
print("Generated \(icnsPath) (\(icns.count) bytes)")
