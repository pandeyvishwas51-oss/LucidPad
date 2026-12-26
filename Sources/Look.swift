import AppKit
import SwiftUI

/// The look of the windows: near black, thin lines and one blue, with macOS showing through the sidebar.
extension Color {
    static let brand = Color(red: 0.227, green: 0.612, blue: 0.961), ink = Color(red: 0.082, green: 0.082, blue: 0.090)
    static let card = Color(red: 0.114, green: 0.114, blue: 0.125), line = Color.white.opacity(0.075)
}
struct Sheer: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView { let v = NSVisualEffectView(); v.material = .sidebar; v.blendingMode = .behindWindow; v.state = .followsWindowActiveState; return v }
    func updateNSView(_ v: NSVisualEffectView, context: Context) {}
}
/// A dark glass orb with light inside and a spectrum on its rim. It stands still, so an open window costs nothing.
struct Orb: View {
    var size: CGFloat
    var body: some View {
        let c = [Color(red: 0.45, green: 0.85, blue: 1), Color(red: 0.6, green: 0.52, blue: 1), Color(red: 1, green: 0.5, blue: 0.75), Color(red: 1, green: 0.78, blue: 0.5), Color(red: 0.5, green: 1, blue: 0.8), Color(red: 0.45, green: 0.85, blue: 1)]
        ZStack {
            Circle().fill(RadialGradient(colors: [Color(red: 0.12, green: 0.30, blue: 0.38), Color(red: 0.01, green: 0.03, blue: 0.05)], center: UnitPoint(x: 0.36, y: 0.32), startRadius: 0, endRadius: size * 0.6))
            Circle().fill(RadialGradient(colors: [Color(red: 0.45, green: 0.85, blue: 1).opacity(0.75), .clear], center: UnitPoint(x: 0.40, y: 0.62), startRadius: 0, endRadius: size * 0.34))
            Circle().strokeBorder(AngularGradient(colors: c, center: .center), lineWidth: size * 0.055)
        }.frame(width: size, height: size).shadow(color: c[0].opacity(0.45), radius: size * 0.18).accessibilityHidden(true)
    }
}
