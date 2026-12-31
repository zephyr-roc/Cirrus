import AppKit

// A cloud cut by two bands of sky, drawn at each native Finder resolution.
func draw(_ size: Int, tile: Bool) throws -> Data {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    defer { NSGraphicsContext.restoreGraphicsState() }
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    let bounds = NSRect(x: 102, y: 102, width: 820, height: 820)
    let plate = NSBezierPath(roundedRect: bounds, xRadius: 193, yRadius: 193)
    let azure = NSColor(srgbRed: 0.12, green: 0.48, blue: 0.96, alpha: 1)
    if tile {
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -14), blur: 29, color: NSColor.black.withAlphaComponent(0.27).cgColor)
        azure.setFill()
        plate.fill()
        context.restoreGState()
        NSGradient(colors: [
            NSColor(srgbRed: 0.17, green: 0.19, blue: 0.75, alpha: 1),
            azure, NSColor(srgbRed: 0.37, green: 0.89, blue: 1, alpha: 1)
        ])!.draw(in: plate, angle: 67)
        NSColor.white.withAlphaComponent(0.28).setStroke()
        plate.lineWidth = 4
        plate.stroke()
    }
    let cloud = NSBezierPath()
    cloud.move(to: NSPoint(x: 198, y: 406))
    cloud.curve(to: NSPoint(x: 340, y: 576), controlPoint1: NSPoint(x: 178, y: 480), controlPoint2: NSPoint(x: 242, y: 572))
    cloud.curve(to: NSPoint(x: 698, y: 609), controlPoint1: NSPoint(x: 396, y: 766), controlPoint2: NSPoint(x: 629, y: 774))
    cloud.curve(to: NSPoint(x: 834, y: 469), controlPoint1: NSPoint(x: 776, y: 604), controlPoint2: NSPoint(x: 840, y: 553))
    cloud.curve(to: NSPoint(x: 198, y: 406), controlPoint1: NSPoint(x: 617, y: 592), controlPoint2: NSPoint(x: 454, y: 303))
    cloud.close()
    (tile ? NSColor.white : azure).setFill()
    cloud.fill()
    let gust = NSBezierPath()
    gust.move(to: NSPoint(x: 248, y: 346))
    gust.curve(to: NSPoint(x: 824, y: 407), controlPoint1: NSPoint(x: 488, y: 279), controlPoint2: NSPoint(x: 615, y: 570))
    gust.curve(to: NSPoint(x: 248, y: 346), controlPoint1: NSPoint(x: 654, y: 455), controlPoint2: NSPoint(x: 451, y: 181))
    gust.close()
    (tile ? NSColor.white : azure).withAlphaComponent(0.79).setFill()
    gust.fill()
    return bitmap.representation(using: .png, properties: [:])!
}

let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for side in [16,32,128,256,512] {
    for scale in [1,2] {
        let name = "icon_\(side)x\(side)" + (scale == 2 ? "@2x.png" : ".png")
        try draw(side * scale, tile: true).write(to: output.appendingPathComponent(name))
    }
}
try draw(512, tile: false).write(to: output.deletingLastPathComponent().appendingPathComponent("Mark.png"))
