import SwiftUI

struct RoutePlannerGlassPanel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(RoamStyle.sea.opacity(0.58), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .modifier(ClearGlassPanel(cornerRadius: 26))
    }
}

struct CyanTextGlow: ViewModifier {
    func body(content: Content) -> some View {
        content.foregroundStyle(Color(red: 0.83, green: 0.96, blue: 0.99))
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
