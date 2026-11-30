import AppKit
import CoreGraphics

let size = CGSize(width: 1024, height: 1024)
let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil,
    pixelsWide: Int(size.width),
    pixelsHigh: Int(size.height),
    bitsPerSample: 8,
    samplesPerPixel: 4,
    hasAlpha: true,
    isPlanar: false,
    colorSpaceName: .deviceRGB,
    bytesPerRow: 0,
    bitsPerPixel: 0
)!

NSGraphicsContext.saveGraphicsState()
let nsCtx = NSGraphicsContext(bitmapImageRep: rep)!
NSGraphicsContext.current = nsCtx
let ctx = nsCtx.cgContext

let pad: CGFloat = 100
let cardRect = CGRect(x: pad, y: pad, width: 1024 - 2 * pad, height: 1024 - 2 * pad)
let cornerRadius: CGFloat = 185
let cardPath = CGPath(roundedRect: cardRect, cornerWidth: cornerRadius, cornerHeight: cornerRadius, transform: nil)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -18), blur: 36, color: NSColor.black.withAlphaComponent(0.45).cgColor)
ctx.setFillColor(NSColor(calibratedRed: 0.08, green: 0.11, blue: 0.25, alpha: 1.0).cgColor)
ctx.addPath(cardPath)
ctx.fillPath()
ctx.restoreGState()

ctx.saveGState()
ctx.addPath(cardPath)
ctx.clip()

let cs = CGColorSpaceCreateDeviceRGB()
let colors = [
    NSColor(calibratedRed: 0.07, green: 0.09, blue: 0.22, alpha: 1.0).cgColor,
    NSColor(calibratedRed: 0.14, green: 0.18, blue: 0.38, alpha: 1.0).cgColor,
    NSColor(calibratedRed: 0.24, green: 0.15, blue: 0.30, alpha: 1.0).cgColor
] as CFArray
let grad = CGGradient(colorsSpace: cs, colors: colors, locations: [0.0, 0.55, 1.0])!
ctx.drawLinearGradient(grad, start: CGPoint(x: 100, y: 924), end: CGPoint(x: 924, y: 100), options: [])

let glowColors = [
    NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.30, alpha: 0.22).cgColor,
    NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.30, alpha: 0.0).cgColor
] as CFArray
let glow = CGGradient(colorsSpace: cs, colors: glowColors, locations: [0.0, 1.0])!
ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 340, y: 740), startRadius: 10, endCenter: CGPoint(x: 340, y: 740), endRadius: 420, options: [])

ctx.setStrokeColor(NSColor(calibratedRed: 0.92, green: 0.75, blue: 0.36, alpha: 0.45).cgColor)
ctx.setLineWidth(6)
let innerRect = cardRect.insetBy(dx: 18, dy: 18)
ctx.addPath(CGPath(roundedRect: innerRect, cornerWidth: cornerRadius - 14, cornerHeight: cornerRadius - 14, transform: nil))
ctx.strokePath()

// South Indian 4x4 chart grid
let gridOrigin = CGPoint(x: 262, y: 176)
let gridSize: CGFloat = 500
let cell = gridSize / 4.0

ctx.setFillColor(NSColor(calibratedRed: 0.95, green: 0.80, blue: 0.42, alpha: 0.10).cgColor)
ctx.fill(CGRect(x: gridOrigin.x, y: gridOrigin.y, width: gridSize, height: gridSize))
ctx.setFillColor(NSColor(calibratedRed: 0.08, green: 0.10, blue: 0.24, alpha: 0.78).cgColor)
ctx.fill(CGRect(x: gridOrigin.x + cell, y: gridOrigin.y + cell, width: cell * 2, height: cell * 2))

ctx.setStrokeColor(NSColor(calibratedRed: 0.94, green: 0.78, blue: 0.40, alpha: 0.92).cgColor)
ctx.setLineWidth(7)
ctx.stroke(CGRect(x: gridOrigin.x, y: gridOrigin.y, width: gridSize, height: gridSize))
ctx.stroke(CGRect(x: gridOrigin.x + cell, y: gridOrigin.y + cell, width: cell * 2, height: cell * 2))

ctx.setLineWidth(5)
for i in 1...3 {
    let x = gridOrigin.x + CGFloat(i) * cell
    let y = gridOrigin.y + CGFloat(i) * cell
    ctx.move(to: CGPoint(x: x, y: gridOrigin.y))
    ctx.addLine(to: CGPoint(x: x, y: gridOrigin.y + cell))
    ctx.move(to: CGPoint(x: x, y: gridOrigin.y + 3 * cell))
    ctx.addLine(to: CGPoint(x: x, y: gridOrigin.y + gridSize))
    ctx.move(to: CGPoint(x: gridOrigin.x, y: y))
    ctx.addLine(to: CGPoint(x: gridOrigin.x + cell, y: y))
    ctx.move(to: CGPoint(x: gridOrigin.x + 3 * cell, y: y))
    ctx.addLine(to: CGPoint(x: gridOrigin.x + gridSize, y: y))
}
ctx.strokePath()

// Radiant Sun emblem
let sunCenter = CGPoint(x: 325, y: 780)
let sunR: CGFloat = 48
ctx.setStrokeColor(NSColor(calibratedRed: 1.0, green: 0.75, blue: 0.28, alpha: 0.95).cgColor)
ctx.setLineWidth(6)
for k in 0..<12 {
    let ang = CGFloat(k) * .pi / 6.0
    ctx.move(to: CGPoint(x: sunCenter.x + cos(ang) * (sunR + 10), y: sunCenter.y + sin(ang) * (sunR + 10)))
    ctx.addLine(to: CGPoint(x: sunCenter.x + cos(ang) * (sunR + 28), y: sunCenter.y + sin(ang) * (sunR + 28)))
}
ctx.strokePath()
ctx.setFillColor(NSColor(calibratedRed: 1.0, green: 0.78, blue: 0.30, alpha: 1.0).cgColor)
ctx.fillEllipse(in: CGRect(x: sunCenter.x - sunR, y: sunCenter.y - sunR, width: sunR * 2, height: sunR * 2))

// Clean crescent Moon clipped inside outer disk
let moonCenter = CGPoint(x: 695, y: 780)
let moonR: CGFloat = 46
ctx.saveGState()
ctx.addEllipse(in: CGRect(x: moonCenter.x - moonR, y: moonCenter.y - moonR, width: moonR * 2, height: moonR * 2))
ctx.clip()
let cutPath = CGMutablePath()
cutPath.addRect(CGRect(x: moonCenter.x - 100, y: moonCenter.y - 100, width: 200, height: 200))
cutPath.addEllipse(in: CGRect(x: moonCenter.x - moonR + 28, y: moonCenter.y - moonR + 14, width: moonR * 1.85, height: moonR * 1.85))
ctx.addPath(cutPath)
ctx.setFillColor(NSColor(calibratedRed: 0.96, green: 0.94, blue: 0.85, alpha: 0.95).cgColor)
ctx.fillPath(using: .evenOdd)
ctx.restoreGState()

// Center monogram
let para = NSMutableParagraphStyle()
para.alignment = .center
let attrs: [NSAttributedString.Key: Any] = [
    .font: NSFont(name: "Georgia-Bold", size: 140) ?? NSFont.boldSystemFont(ofSize: 140),
    .foregroundColor: NSColor(calibratedRed: 0.98, green: 0.85, blue: 0.48, alpha: 1.0),
    .paragraphStyle: para
]
NSAttributedString(string: "JH", attributes: attrs)
    .draw(in: CGRect(x: gridOrigin.x + cell, y: gridOrigin.y + cell + 42, width: cell * 2, height: 175))

let subAttrs: [NSAttributedString.Key: Any] = [
    .font: NSFont(name: "HelveticaNeue-Medium", size: 30) ?? NSFont.systemFont(ofSize: 30, weight: .medium),
    .foregroundColor: NSColor(calibratedRed: 0.86, green: 0.82, blue: 0.68, alpha: 0.90),
    .kern: 8.0,
    .paragraphStyle: para
]
NSAttributedString(string: "HORA", attributes: subAttrs)
    .draw(in: CGRect(x: gridOrigin.x + cell, y: gridOrigin.y + cell + 20, width: cell * 2, height: 40))

ctx.restoreGState()
NSGraphicsContext.restoreGraphicsState()

let png = rep.representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
