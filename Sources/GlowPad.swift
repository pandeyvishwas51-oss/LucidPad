import AppKit
import Metal
import QuartzCore
import SwiftUI

/// Where everything sits when the pad grows out of the notch. The light and the labels both use it, so they always agree. Points, from the top left of the window.
struct NotchPlan {
    static let side: CGFloat = 90, below: CGFloat = 90
    let notch: CGSize, k: CGFloat, pad: CGSize      // the trackpad, in points
    init(notch: CGSize, mm: CGSize, k: CGFloat) { self.notch = notch; self.k = k; let w = 348 * k; pad = CGSize(width: w, height: w * mm.height / mm.width) }
    var full: CGSize { CGSize(width: pad.width + 28 * k, height: notch.height + 8 * k + pad.height + 14 * k) }
    var small: CGSize { CGSize(width: max(notch.width + 40, 270 * k), height: notch.height + 50 * k) }
    var window: CGSize { CGSize(width: full.width + Self.side * 2, height: full.height + Self.below) }
    var origin: CGPoint { CGPoint(x: (window.width - pad.width) / 2, y: notch.height + 8 * k) }
    func rect(_ r: CGRect, _ mm: CGSize) -> CGRect { let s = pad.width / mm.width; return CGRect(x: origin.x + r.minX * s, y: origin.y + (mm.height - r.maxY) * s, width: r.width * s, height: r.height * s) }
    func point(_ p: CGPoint, _ mm: CGSize) -> CGPoint { let s = pad.width / mm.width; return CGPoint(x: origin.x + p.x * s, y: origin.y + (mm.height - p.y) * s) }
    static func notch(of s: NSScreen?) -> CGSize {
        guard let s, s.safeAreaInsets.top > 0, let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea else { return CGSize(width: 180, height: 0) }
        return CGSize(width: s.frame.width - l.width - r.width, height: s.safeAreaInsets.top)
    }
}
extension HUDState {
    /// The glowing pad stays on screen through all of these. Questions and problems keep their own card.
    var glows: Bool { switch self { case .hidden, .map, .level, .steps, .buttons, .drawing, .done, .matched: return true; default: return false } }
}
extension HUDModel { /// The whole pad, or only a small strip under the notch once the key is up.
    var wide: Bool { holding || lit != nil || state == .map || state == .drawing } }

/// Black glass that grows out of the notch, with a moving spectrum on its rim and light under the finger.
struct GlowPad: View {
    @ObservedObject var hud: HUDModel
    var plan: NotchPlan
    @State private var shown = false
    private static let spectrum = AngularGradient(colors: [Color(red: 0.45, green: 0.8, blue: 1), Color(red: 0.6, green: 0.52, blue: 1), Color(red: 1, green: 0.5, blue: 0.75), Color(red: 1, green: 0.75, blue: 0.45), Color(red: 0.5, green: 1, blue: 0.8), Color(red: 0.45, green: 0.8, blue: 1)], center: .center)
    var body: some View {
        let k = plan.k, visible = hud.state != .hidden && shown
        ZStack(alignment: .topLeading) {
            GlowCanvas(hud: hud, plan: plan)
            labels.opacity(visible && hud.wide ? 1 : 0).scaleEffect(visible && hud.wide ? 1 : 0.92, anchor: .top)
            small.frame(width: plan.small.width - 40 * k, height: 50 * k).offset(x: (plan.window.width - plan.small.width) / 2 + 20 * k, y: plan.notch.height).opacity(visible && !hud.wide ? 1 : 0)
        }
        .frame(width: plan.window.width, height: plan.window.height, alignment: .topLeading).foregroundStyle(.white).environment(\.colorScheme, .dark)
        .animation(.easeOut(duration: 0.18), value: hud.wide).animation(.easeOut(duration: 0.14), value: hud.state.kind)
        .onAppear { withAnimation(.easeOut(duration: 0.22).delay(0.07)) { shown = true } }
    }
    @ViewBuilder private var labels: some View {
        let g = PadGeometry(hud.layout, hud.sizes, size: hud.pad), k = plan.k
        ZStack(alignment: .topLeading) {
            ForEach(g.parts.indices, id: \.self) { i in
                let z = g.parts[i].zone, r = plan.rect(g.parts[i].rect, hud.pad), power = hud.lit == nil ? 0.82 : hud.lit == z ? 1 : 0.38
                Group {
                    switch z {
                    case .button(let b): VStack(spacing: 4 * k) { ActionIcon(action: hud.layout.buttons[b], size: 14 * k); Text(hud.layout.buttons[b].label).font(.system(size: 9 * k, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7).opacity(0.8) }.padding(.horizontal, 5 * k)
                    case .side(.bottom): let s = hud.layout.bottom; HStack { Image(systemName: s.kind == .arrows ? "backward.fill" : "chevron.left"); Spacer(); Text(s.label).font(.system(size: 9 * k, weight: .medium)).opacity(0.8); Spacer(); Image(systemName: s.kind == .arrows ? "forward.fill" : "chevron.right") }.font(.system(size: 10 * k, weight: .medium)).padding(.horizontal, 14 * k)
                    case .side(let s): VStack { Spacer(); Image(systemName: hud.layout[s].kind.symbol).font(.system(size: 12 * k, weight: .medium)).padding(.bottom, 12 * k) }
                    case .middle: middle
                    }
                }.frame(width: r.width, height: r.height).opacity(z == .middle ? 1 : power).offset(x: r.minX, y: r.minY)
            }
            if hud.state == .drawing {
                let line = Path { $0.addLines(hud.trail.map { plan.point($0, hud.pad) }) }, round = { (w: CGFloat) in StrokeStyle(lineWidth: w * k, lineCap: .round, lineJoin: .round) }
                line.stroke(Self.spectrum, style: round(10)).blur(radius: 9); line.stroke(Self.spectrum, style: round(4)); line.stroke(.white.opacity(0.85), style: round(1.6))
            }
        }
    }
    /// What is happening, large and quiet in the empty middle.
    @ViewBuilder private var middle: some View {
        let k = plan.k
        VStack(spacing: 1) {
            switch hud.state {
            case .level(let s, let v, let fine): Text(v.map { fine ? String(format: "%.1f", $0 * 100) : "\(Int(($0 * 100).rounded()))" } ?? "…").font(.system(size: 46 * k, weight: .thin, design: .rounded)).monospacedDigit(); word(s.label)
            case .steps(let s, let up, let count, _):
                HStack(spacing: 14 * k) { Image(systemName: "chevron.left").opacity(up == false ? 1 : 0.2); Text("\(count)").font(.system(size: 42 * k, weight: .thin, design: .rounded)).monospacedDigit(); Image(systemName: "chevron.right").opacity(up == true ? 1 : 0.2) }.font(.system(size: 17 * k, weight: .light)); word(s.label)
            case .buttons(let i, let cancelling): if cancelling { Image(systemName: "xmark").font(.system(size: 32 * k, weight: .light)).frame(height: 46 * k) } else { ActionIcon(action: hud.layout.buttons[i], size: 32 * k).frame(height: 46 * k) }; word(cancelling ? "Lift to cancel" : hud.layout.buttons[i].label)
            case .done(let name, let symbol): Image(systemName: symbol).font(.system(size: 32 * k, weight: .light)).frame(height: 46 * k); word(name)
            case .matched(let s): ShapeThumb(points: s.samples.first ?? [], width: 2 * k).frame(width: 40 * k, height: 40 * k); word(s.action.label)
            default: EmptyView()
            }
        }.padding(.bottom, 26 * k)
    }
    private func word(_ s: String) -> some View { Text(s).font(.system(size: 11 * plan.k, weight: .medium)).foregroundStyle(.white.opacity(0.6)).lineLimit(1) }
    @ViewBuilder private var small: some View {
        let k = plan.k, f = Font.system(size: 13 * k, weight: .medium)
        switch hud.state {
        case .level(let s, let v, _): HStack(spacing: 12 * k) { Image(systemName: s.kind.symbol).font(f); GeometryReader { g in Capsule().fill(.white.opacity(0.14)).overlay(alignment: .leading) { Capsule().fill(.white.opacity(0.92)).frame(width: g.size.width * (v ?? 0)) } }.frame(height: 5 * k); Text("\(Int(((v ?? 0) * 100).rounded()))").font(f.monospacedDigit()).frame(width: 28 * k, alignment: .trailing) }
        case .steps(let s, _, let count, _): HStack { Image(systemName: s.kind.symbol); Text(s.label); Spacer(); Text("\(count)").monospacedDigit() }.font(f)
        case .done(let name, let symbol): HStack(spacing: 9 * k) { Image(systemName: symbol); Text(name) }.font(f)
        case .matched(let s): HStack(spacing: 9 * k) { ShapeThumb(points: s.samples.first ?? [], width: 1.8 * k).frame(width: 20 * k, height: 18 * k); Text(s.action.label) }.font(f)
        default: Color.clear
        }
    }
}

/// An app's own icon on a button that opens it, otherwise the button's symbol.
struct ActionIcon: View {
    var action: PadAction, size: CGFloat
    private static var kept: [String: NSImage] = [:]
    private static func icon(_ path: String) -> NSImage? { if let i = kept[path] { return i }; guard FileManager.default.fileExists(atPath: path) else { return nil }; let i = NSWorkspace.shared.icon(forFile: path); kept[path] = i; return i }
    var body: some View {
        if action.kind == .openApp, action.symbol.isEmpty, let i = Self.icon(action.value) { Image(nsImage: i).resizable().interpolation(.high).frame(width: size * 1.45, height: size * 1.45).frame(height: size * 1.15) }
        else { Image(systemName: action.icon).font(.system(size: size, weight: size > 24 ? .light : .medium)).foregroundStyle(Recorder.shared.isOn(action.kind) ? Color(red: 1, green: 0.27, blue: 0.3) : .white).frame(height: size * 1.15) }
    }
}

struct GlowCanvas: NSViewRepresentable {
    var hud: HUDModel, plan: NotchPlan
    func makeNSView(context: Context) -> GlowLight { GlowLight(hud, plan) }
    func updateNSView(_ v: GlowLight, context: Context) { v.plan = plan }
}

/// Draws the glass and its light on the graphics chip, in step with the display, and only while the window is up.
final class GlowLight: NSView {
    private let hud: HUDModel, glass = CAMetalLayer()
    var plan: NotchPlan
    /// Frames handed over but not yet on the screen. With two waiting, a frame is skipped: asking for a third would make the whole app wait.
    private var waiting = 0, sent = 0.0
    /// Smooth while something moves. With the pad just lying open, the slow light needs few frames, and the processor gets its rest.
    private func pace(_ r: Float) { if r != rate, let clock { rate = r; clock.preferredFrameRateRange = CAFrameRateRange(minimum: r, maximum: r, preferred: r) } }
    private var clock: CADisplayLink?, rate: Float = 0
    private var before = CACurrentMediaTime()
    private var size = CGSize.zero, speed = CGSize.zero, energy = 0.0, finger = CGPoint.zero, last: CGPoint?, near = 0.0, lit = CGRect.zero, warm = 0.0, open = 0.0, wide = 0.0, levels: [Side: Double] = [:], across = false, level = -1.0
    /// The chip, its queue and the finished shader, made once for every pad.
    private struct Kitchen {
        let chip: MTLDevice, line: MTLCommandQueue, look: MTLRenderPipelineState
        init?() {
            guard let chip = MTLCreateSystemDefaultDevice(), let line = chip.makeCommandQueue() else { return nil }
            let how = MTLRenderPipelineDescriptor(); how.colorAttachments[0].pixelFormat = .bgra8Unorm
            do {
                let code = try chip.makeLibrary(source: GlowLight.shader, options: nil)
                how.vertexFunction = code.makeFunction(name: "sheet"); how.fragmentFunction = code.makeFunction(name: "glass")
                look = try chip.makeRenderPipelineState(descriptor: how)
            } catch { return nil }
            self.chip = chip; self.line = line
        }
    }
    private static let kitchen = Kitchen()
    /// Reading it once builds the shader, away from the main thread, so the first tap doesn't wait for it.
    static func prepare() { Thread.detachNewThread { _ = works } }
    static var works: Bool { kitchen != nil }

    init(_ h: HUDModel, _ p: NotchPlan) {
        hud = h; plan = p; size = p.notch; super.init(frame: .zero)
        glass.device = Self.kitchen?.chip; glass.isOpaque = false; wantsLayer = true
    }
    required init(coder: NSCoder) { fatalError("made in code only") }
    override func makeBackingLayer() -> CALayer { glass }
    /// Clicks go to whatever is underneath.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    /// The clock runs only while there is a window to light.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow(); clock?.invalidate(); clock = nil; rate = 0; before = CACurrentMediaTime()
        if window != nil, Self.works { clock = displayLink(target: self, selector: #selector(step)); clock?.add(to: .main, forMode: .common); pace(60) }
    }

    @objc private func step() {
        let now = CACurrentMediaTime(), dt = min(0.05, max(0.001, now - before)); before = now
        let on = hud.state != .hidden, full = on && hud.wide, goal = !on ? plan.notch : full ? plan.full : plan.small, still = Motion.reduced
        func ease(_ v: inout Double, _ to: Double, _ rate: Double) { v += (to - v) * (1 - exp(-dt * rate)) }
        // A soft spring, so the glass lands instead of stopping. Never past the end when it closes.
        if still { size = goal } else {
            for _ in 0..<4 { let h = dt / 4, stiff = 330.0, damp = on ? 29.0 : 37.0
                speed.width += (stiff * (goal.width - size.width) - damp * speed.width) * h; speed.height += (stiff * (goal.height - size.height) - damp * speed.height) * h
                size.width += speed.width * h; size.height += speed.height * h }
        }
        ease(&open, on ? 1 : 0, on ? 16 : 13); ease(&wide, full ? 1 : 0, 14)
        if let f = hud.finger {
            let p = plan.point(f, hud.pad); if near < 0.03 { finger = p }
            let moved = last.map { hypot(p.x - $0.x, p.y - $0.y) / dt } ?? 0; last = p
            ease(&energy, min(1, moved / 420), 9); finger.x += (p.x - finger.x) * (1 - exp(-dt * 38)); finger.y += (p.y - finger.y) * (1 - exp(-dt * 38)); ease(&near, 1, 20)
        } else { last = nil; ease(&energy, 0, 4); ease(&near, 0, 9) }
        let g = PadGeometry(hud.layout, hud.sizes, size: hud.pad)
        if let z = hud.lit, z != .middle {
            let r = plan.rect(g.rect(z), hud.pad); if warm < 0.05 || z != .middle && abs(lit.midY - r.midY) > 40 { lit = r } else { let e = 1 - exp(-dt * 26); lit = CGRect(x: lit.minX + (r.minX - lit.minX) * e, y: lit.minY + (r.minY - lit.minY) * e, width: lit.width + (r.width - lit.width) * e, height: lit.height + (r.height - lit.height) * e) }
            ease(&warm, 1, 18); if case .side(let s) = z { across = s == .bottom; level = hud.levels[s] ?? -1 } else { across = true; level = -1 }
        } else { ease(&warm, 0, 7) }
        for s in Side.allCases { if let v = hud.levels[s] { var x = levels[s] ?? 0; ease(&x, v, 22); levels[s] = x } else { levels[s] = nil } }
        let calm = on && hud.finger == nil && near < 0.02 && warm < 0.02 && energy < 0.02 && abs(speed.width) + abs(speed.height) < 1 && abs(size.height - goal.height) < 0.5
        pace(calm ? (still ? 4 : 12) : 60)
        paint(g, at: still ? 0 : fmod(now, 3600))
    }
    private func paint(_ g: PadGeometry, at time: Double) {
        guard let kitchen = Self.kitchen, bounds.width > 4, bounds.height > 4 else { return }
        let sharp = convertToBacking(bounds).size, px = Double(sharp.width / bounds.width)
        if glass.drawableSize != sharp { glass.drawableSize = sharp; glass.contentsScale = sharp.width / bounds.width }
        func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> SIMD4<Float> { SIMD4(Float(a), Float(b), Float(c), Float(d)) }
        func q(_ r: CGRect) -> SIMD4<Float> { f(r.minX, r.minY, r.width, r.height) }
        let zones = g.parts.filter { $0.zone != .middle }.prefix(11), mid = plan.rect(g.rect(.middle), hud.pad)
        let left = Double(bounds.width - size.width) * 0.5
        var u: [SIMD4<Float>] = [f(bounds.width, bounds.height, px, time), f(left, 0, size.width, size.height), f(26 * plan.k, energy, open, plan.notch.height), f(finger.x, finger.y, near, wide), q(lit), f(warm, level, across ? 1 : 0, 0), q(mid), f(Double(zones.count), 0, 0, 0)]
        u += zones.map { q(plan.rect($0.rect, hud.pad)) }; u += Array(repeating: .zero, count: 19 - u.count)
        u += zones.map { if case .side(let s) = $0.zone { return f(levels[s] ?? -1, 0, 0, 0) }; return f(-1, 0, 0, 0) }; u += Array(repeating: .zero, count: 30 - u.count)
        let now = CACurrentMediaTime(); if waiting >= 2 { if now - sent < 0.5 { return }; waiting = 0 }
        guard let sheet = glass.nextDrawable(), let order = kitchen.line.makeCommandBuffer() else { return }
        let pass = MTLRenderPassDescriptor(), target = pass.colorAttachments[0]!; target.texture = sheet.texture; target.loadAction = .dontCare; target.storeAction = .store
        guard let pen = order.makeRenderCommandEncoder(descriptor: pass) else { return }
        pen.setRenderPipelineState(kitchen.look)
        u.withUnsafeBytes { pen.setFragmentBytes($0.baseAddress!, length: $0.count, index: 0) }
        pen.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3); pen.endEncoding()
        waiting += 1; sent = now; sheet.addPresentedHandler { [weak self] _ in DispatchQueue.main.async { if let self, self.waiting > 0 { self.waiting -= 1 } } }
        order.present(sheet); order.commit()
    }

    private static let shader = """
    #include <metal_stdlib>
    using namespace metal;
    // One triangle big enough to cover the window.
    vertex float4 sheet(uint i [[vertex_id]]) { float2 c = float2(i == 1 ? 3. : -1., i == 2 ? 3. : -1.); return float4(c, 0., 1.); }
    // Distance to a rectangle with round corners, negative inside.
    static float box(float2 p, float2 half_, float r) {
        float2 out = abs(p) - (half_ - r);
        if (out.x > 0. && out.y > 0.) return length(out) - r;
        return max(out.x, out.y) - r;
    }
    static float zone(float2 p, float4 r, float inset, float radius) { return box(p - r.xy - r.zw * .5, r.zw * .5 - inset, radius); }
    static float melt(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
    // Round the colour wheel, softened towards sky blue.
    static float3 spectrum(float h) { float3 w = clamp(abs(fract(h + float3(0., .667, .333)) * 6. - 3.) - 1., 0., 1.); return mix(w * w * (3. - 2. * w), float3(.42, .66, 1.), .30); }
    fragment float4 glass(float4 at [[position]], constant float4 *u [[buffer(0)]]) {
        float2 win = u[0].xy, p = at.xy / u[0].z; float t = u[0].w;
        float4 b = u[1]; float energy = u[2].y, open = u[2].z, notch = u[2].w, wide = u[3].w;
        float2 half_ = float2(b.z, b.w + 80.) * .5, mid = float2(b.x + b.z * .5, (b.w - 80.) * .5);
        float r = min(u[2].x, b.w * .45), d = box(p - mid, half_, r), solid = melt(d, p.y, 16.);        // the top corners flow into the screen's edge
        float2 rel = (p - float2(mid.x, b.w * .45)) / float2(b.z, b.w); float turn = atan2(rel.y, rel.x) / 6.2832;
        float hue = turn + t * .06, flow = .5 + .5 * sin(turn * 12.566 + t * 1.1) * sin(turn * 18.85 - t * .7);
        float3 tint = spectrum(hue);
        if (solid > 0.) {
            float fade = smoothstep(0., 50., min(p.x, win.x - p.x)) * smoothstep(0., 50., win.y - p.y), o = max(d, 0.);
            float a = (exp(-o * .26) * .95 + exp(-o * .050) * .62) * (.35 + .65 * flow) * (.62 + .6 * energy) * open * fade;
            float3 halo = tint * a; return float4(halo, saturate(max3(halo.r, halo.g, halo.b)));
        }
        float cover = smoothstep(0., -.7, solid), low = smoothstep(notch, notch + 70., p.y);
        float3 light = float3(0);
        float under = smoothstep(notch * .35, notch + 14., p.y) * open;
        light += mix(float3(1), tint * 1.25, .72) * smoothstep(-1.9, -.8, d) * (.55 + .95 * flow) * under;     // the rim
        light += tint * exp(d * .085) * .20 * (.3 + .7 * flow) * (.7 + energy) * under;                       // and its light in the glass
        if (wide > .01) {
            float3 pad = float3(0); int n = int(u[7].x);
            for (int i = 0; i < n; i++) {
                float4 z = u[8 + i]; float dz = zone(p, z, 2.5, 9.), v = u[19 + i].x;
                pad += (smoothstep(1., .1, abs(dz + .5)) * .13 + smoothstep(.5, -.5, dz) * .035) * float3(.86, .92, 1.);
                if (v >= 0.) { float up = (z.y + z.w - 2.5 - p.y) / (z.w - 5.); pad += smoothstep(.5, -.5, dz) * smoothstep(.006, -.006, up - v) * .13 * float3(.8, .9, 1.); }
            }
            float4 z = u[4]; float on = u[5].x, v = u[5].y, dl = zone(p, z, 2.5, 9.), along = u[5].z > .5 ? (p.x - z.x) / z.z : (z.y + z.w - p.y) / z.w;
            float3 hot = spectrum(along * .55 + t * .10 + .55);
            float inside = smoothstep(.5, -.5, dl), fill = .22;
            if (v >= 0.) { float top = v + (sin(p.x * .32 + t * 5.) * .5 + sin(p.x * .19 - t * 3.3) * .5) * (.004 + .012 * energy); fill = .10 + smoothstep(.006, -.006, along - top) * (.42 + .30 * along) + exp(-abs(along - top) * 46.) * .55; }
            pad += (hot * (inside * fill + smoothstep(1.4, 0., abs(dl + .5)) * .95 + exp(-max(dl, 0.) * .11) * step(0., dl) * .30)) * on;
            float2 f = p - u[3].xy; float far = length(f);                                                   // light under the finger, split as by a prism
            float3 split = float3(exp(-far * .058), exp(-far * .070), exp(-far * .054));
            pad += (split * mix(float3(1), spectrum(t * .12 + far * .010), .75) * .62 + exp(-far * far * .012) * .75) * u[3].z;
            float4 m = u[6]; float x = (p.x - m.x - m.z * .5) / (m.z * .5), y = (p.y - (m.y + m.w - 24.)) / 20.;    // the thin living line
            // A string at rest that swings when the finger moves, bright in the middle and gone at both ends.
            float ends = saturate(1. - x * x), swing = sin(t * 2.2) * cos(x * 4.7) * (.10 + .65 * energy) * ends, off = (y - swing) * (1.5 + 4. * (1. - ends));
            pad += spectrum(x * .4 - t * .05) * (1. / (1. + off * off * 70.)) * ends * ends * step(m.x, p.x) * step(p.x, m.x + m.z) * (.75 + .5 * energy);
            light += pad * wide;
        }
        light = 1. - exp(-1.35 * light);        // bright parts roll off like film
        float alpha = mix(1., .93, low);
        float3 c = float3(.010, .012, .020) * low * alpha + light;
        return float4(c, max(alpha, saturate(max3(c.r, c.g, c.b)))) * cover;
    }
    """
}
