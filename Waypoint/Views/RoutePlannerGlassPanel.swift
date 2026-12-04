import SwiftUI

struct RoutePlannerGlassPanel: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    private let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
    @ViewBuilder func body(content: Content) -> some View {
        if reduceTransparency {
            content.background(Color(white: 0.10), in: shape)
        } else if #available(iOS 26.0, *) {
            content
                .background(Color.black.opacity(0.50), in: shape)
                .glassEffect(.clear.tint(.black.opacity(0.18)), in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .background(Color.black.opacity(0.50), in: shape)
        }
    }
}

struct CyanTextGlow: ViewModifier {
    func body(content: Content) -> some View {
        content.foregroundStyle(MapControlPalette.glowingCyan)
            .shadow(color: .black, radius: 1, x: 0, y: 1)
            .shadow(color: .black.opacity(0.8), radius: 2)
            .shadow(color: MapControlPalette.glowingCyan.opacity(0.18), radius: 1)
    }
}

/// Apply the halo only to text, keeping blur layers and glass panels out of the effect.
struct PlannerText: View {
    private let text: Text
    init(_ key: LocalizedStringKey) { text = Text(key) }
    init<S: StringProtocol>(_ value: S) { text = Text(value) }
    init(_ date: Date, style: Text.DateStyle) { text = Text(date, style: style) }
    private init(text: Text) { self.text = text }
    static func + (lhs: Self, rhs: Self) -> Self { Self(text: lhs.text + rhs.text) }
    var body: some View { text.fontWeight(.medium).modifier(CyanTextGlow()) }
}
