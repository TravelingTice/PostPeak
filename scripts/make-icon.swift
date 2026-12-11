import AppKit

let size: CGFloat = 1024
let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { _ in
    let ctx = NSGraphicsContext.current!.cgContext
    let tile = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = .black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = 28
    shadow.shadowOffset = NSSize(width: 0, height: -12)
    shadow.set()
    NSColor.black.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    shape.addClip()
    NSGradient(colors: [
        NSColor(srgbRed: 0.09, green: 0.07, blue: 0.20, alpha: 1),
        NSColor(srgbRed: 0.20, green: 0.10, blue: 0.36, alpha: 1),
    ])!.draw(in: tile, angle: 90)

    let green = NSColor(srgbRed: 0x34 / 255, green: 0xC7 / 255, blue: 0x59 / 255, alpha: 1)
    let orange = NSColor(srgbRed: 1, green: 0x95 / 255, blue: 0, alpha: 1)
    let red = NSColor(srgbRed: 1, green: 0x3B / 255, blue: 0x30 / 255, alpha: 1)

    for (y, a) in [(380.0, 0.10), (560.0, 0.10)] {
        let line = NSBezierPath()
        line.move(to: NSPoint(x: 100, y: y))
        line.line(to: NSPoint(x: 924, y: y))
        line.setLineDash([18, 18], count: 2, phase: 0)
        line.lineWidth = 6
        NSColor.white.withAlphaComponent(a).setStroke()
        line.stroke()
    }

    let peak = NSPoint(x: 540, y: 730)
    let curve = NSBezierPath()
    curve.move(to: NSPoint(x: 100, y: 260))
    curve.curve(to: NSPoint(x: 330, y: 330), controlPoint1: NSPoint(x: 200, y: 250), controlPoint2: NSPoint(x: 250, y: 250))
    curve.curve(to: peak, controlPoint1: NSPoint(x: 420, y: 420), controlPoint2: NSPoint(x: 460, y: 730))
    curve.curve(to: NSPoint(x: 760, y: 380), controlPoint1: NSPoint(x: 620, y: 730), controlPoint2: NSPoint(x: 660, y: 420))
    curve.curve(to: NSPoint(x: 924, y: 300), controlPoint1: NSPoint(x: 860, y: 340), controlPoint2: NSPoint(x: 880, y: 300))

    let heat = NSGradient(colorsAndLocations: (green, 0.0), (green, 0.25), (orange, 0.5), (red, 0.78), (red, 1.0))!

    let area = curve.copy() as! NSBezierPath
    area.line(to: NSPoint(x: 924, y: 100))
    area.line(to: NSPoint(x: 100, y: 100))
    area.close()
    NSGraphicsContext.saveGraphicsState()
    area.addClip()
    NSGradient(colors: [red.withAlphaComponent(0.45), orange.withAlphaComponent(0.15), .clear])!
        .draw(from: NSPoint(x: 0, y: 730), to: NSPoint(x: 0, y: 100), options: [])
    NSGraphicsContext.restoreGraphicsState()

    ctx.saveGState()
    ctx.setLineWidth(44)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.addPath(curve.cgPath)
    ctx.replacePathWithStrokedPath()
    ctx.clip()
    heat.draw(from: NSPoint(x: 0, y: 260), to: NSPoint(x: 0, y: 730), options: [])
    ctx.restoreGState()

    for (r, a) in [(120.0, 0.12), (82.0, 0.22)] {
        red.withAlphaComponent(a).setFill()
        NSBezierPath(ovalIn: NSRect(x: peak.x - r, y: peak.y - r, width: r * 2, height: r * 2)).fill()
    }
    NSColor.white.setFill()
    NSBezierPath(ovalIn: NSRect(x: peak.x - 48, y: peak.y - 48, width: 96, height: 96)).fill()
    red.setFill()
    NSBezierPath(ovalIn: NSRect(x: peak.x - 32, y: peak.y - 32, width: 64, height: 64)).fill()
    return true
}

let out = CommandLine.arguments[1]
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                           bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
image.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024))
NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
