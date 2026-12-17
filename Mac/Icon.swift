import AppKit

let dir = URL(fileURLWithPath: "output/AppIcon.iconset")
try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let image = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: n, pixelsHigh: n, bitsPerSample: 8,
           samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        let ctx = NSGraphicsContext(bitmapImageRep: image)!
        NSGraphicsContext.current = ctx
        let c = ctx.cgContext
        c.scaleBy(x: CGFloat(n)/1024, y: CGFloat(n)/1024)
        let base = NSBezierPath(roundedRect: NSRect(x: 87, y: 87, width: 850, height: 850), xRadius: 192, yRadius: 192)
        c.saveGState()
        c.setShadow(offset: CGSize(width: 0, height: -12), blur: 20, color: NSColor.black.withAlphaComponent(0.35).cgColor)
        NSColor.black.setFill(); base.fill()
        c.restoreGState()
        let dark = NSColor(srgbRed: 0.045, green: 0.075, blue: 0.11, alpha: 1)
        NSGradient(starting: NSColor(srgbRed: 0.18, green: 0.27, blue: 0.31, alpha: 1), ending: dark)!.draw(in: base, angle: -70)
        c.translateBy(x: 512, y: 512)
        let ring = NSBezierPath(ovalIn: NSRect(x: -311, y: -311, width: 622, height: 622))
        ring.lineWidth = 12
        NSColor.white.withAlphaComponent(0.27).setStroke(); ring.stroke()
        for i in 0..<6 {
            let b = NSBezierPath()
            b.move(to: NSPoint(x: -54, y: 270))
            b.curve(to: NSPoint(x: 184, y: 206), controlPoint1: NSPoint(x: 26, y: 289), controlPoint2: NSPoint(x: 121, y: 264))
            b.line(to: NSPoint(x: -46, y: 73))
            b.line(to: NSPoint(x: -54, y: 270))
            b.close()
            NSColor(srgbRed: 0.23 + CGFloat(i)*0.065, green: 0.71 + CGFloat(i)*0.05, blue: 0.66 + CGFloat(i)*0.038, alpha: 1).setFill()
            b.fill()
            c.rotate(by: -.pi/3)
        }
        let rec = NSBezierPath(ovalIn: NSRect(x: -47, y: -47, width: 94, height: 94))
        NSColor(srgbRed: 1, green: 0.37, blue: 0.23, alpha: 1).setFill(); rec.fill()
        ctx.flushGraphics()
        try image.representation(using: .png, properties: [:])!.write(to: dir.appendingPathComponent("icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"))
    }
}
