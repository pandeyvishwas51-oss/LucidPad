import AppKit
// Draws both apps' icons: the same dark tile, with one part lit.
let kind = CommandLine.arguments[1], out = CommandLine.arguments[2]
func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let s = CGFloat(px) / 1024, c = NSGraphicsContext.current!.cgContext; c.scaleBy(x: s, y: s)
    let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186)
    c.saveGState(); c.setShadow(offset: CGSize(width: 0, height: -10 * s), blur: 24 * s, color: NSColor.black.withAlphaComponent(0.3).cgColor); NSColor(srgbRed: 0.13, green: 0.14, blue: 0.16, alpha: 1).setFill(); tile.fill(); c.restoreGState()
    NSGradient(colors: [NSColor(srgbRed: 0.23, green: 0.25, blue: 0.28, alpha: 1), NSColor(srgbRed: 0.10, green: 0.11, blue: 0.13, alpha: 1)])!.draw(in: tile, angle: -90)
    let lit = NSColor(srgbRed: 0.31, green: 0.83, blue: 0.72, alpha: 1), quiet = NSColor.white.withAlphaComponent(0.16)
    func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ col: NSColor) { col.setFill(); NSBezierPath(roundedRect: NSRect(x: x, y: y, width: w, height: h), xRadius: r, yRadius: r).fill() }
    if kind == "lucidpad" {
        let space = CGColorSpaceCreateDeviceRGB(); func col(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor { CGColor(red: r, green: g, blue: b, alpha: a) }
        c.saveGState(); tile.addClip(); c.drawLinearGradient(CGGradient(colorsSpace: space, colors: [col(0.10, 0.15, 0.19), col(0.02, 0.03, 0.05)] as CFArray, locations: [0, 1])!, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 100), options: [])
        // A glass trackpad with a spectrum around it and light where a finger would be.
        let r = CGRect(x: 232, y: 322, width: 560, height: 380), pad = CGPath(roundedRect: r, cornerWidth: 84, cornerHeight: 84, transform: nil)
        func rim(_ w: CGFloat) { for i in 0..<180 { let a = CGFloat(i) / 180 * 2 * .pi, h = CGFloat(i) / 180
            c.saveGState(); c.addPath(pad.copy(strokingWithWidth: w, lineCap: .round, lineJoin: .round, miterLimit: 1)); c.clip()
            c.move(to: CGPoint(x: 512, y: 512)); c.addLine(to: CGPoint(x: 512 + cos(a - 0.004) * 800, y: 512 + sin(a - 0.004) * 800)); c.addLine(to: CGPoint(x: 512 + cos(a + 0.039) * 800, y: 512 + sin(a + 0.039) * 800)); c.closePath()
            func p(_ o: CGFloat) -> CGFloat { 0.62 + 0.38 * cos(2 * .pi * (h + o)) }; c.setFillColor(col(p(0.45), p(0.75) * 0.9, 1)); c.fillPath(); c.restoreGState() } }
        c.saveGState(); c.setShadow(offset: .zero, blur: 90 * s, color: col(0.35, 0.65, 1, 0.8)); c.addPath(pad); c.setFillColor(col(0.01, 0.02, 0.03)); c.fillPath(); c.restoreGState()
        c.saveGState(); c.addPath(pad); c.clip(); c.drawRadialGradient(CGGradient(colorsSpace: space, colors: [col(0.95, 0.99, 1), col(0.42, 0.78, 1, 0.75), col(0.35, 0.30, 0.95, 0.25), col(0.1, 0.1, 0.5, 0)] as CFArray, locations: [0, 0.16, 0.5, 1])!, startCenter: CGPoint(x: 600, y: 478), startRadius: 0, endCenter: CGPoint(x: 600, y: 478), endRadius: 290, options: []); c.restoreGState()
        rim(22); c.restoreGState()
    } else {
        for (i, h) in [0.42, 0.78, 0.58].enumerated() { let x = 292 + CGFloat(i) * 164; bar(x, 292, 112, 440, 44, quiet); bar(x, 292, 112, 440 * h, 44, i == 1 ? lit : NSColor.white.withAlphaComponent(0.92)) }
    }
    NSGraphicsContext.restoreGraphicsState(); return rep.representation(using: .png, properties: [:])!
}
try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
for p in [16, 32, 128, 256, 512] { try! draw(p).write(to: URL(fileURLWithPath: "\(out)/icon_\(p)x\(p).png")); try! draw(p * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(p)x\(p)@2x.png")) }
