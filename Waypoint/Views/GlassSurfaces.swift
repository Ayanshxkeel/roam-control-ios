import SwiftUI

enum RoamStyle {
    static let sea = Color(red: 0.025, green: 0.074, blue: 0.119)
    static let panel = Color(red: 0.045, green: 0.122, blue: 0.178)
    static let aqua = Color(red: 0.32, green: 0.96, blue: 0.92)
    static let rim = LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.04), aqua.opacity(0.16)],
                                    startPoint: .topLeading, endPoint: .bottomTrailing)
}

struct RoamBackdrop: View {
    var body: some View {
        ZStack {
            RoamStyle.sea
            RadialGradient(colors: [Color.teal.opacity(0.27), .clear],
                           center: .topLeading, startRadius: 4, endRadius: 470)
            RadialGradient(colors: [Color.blue.opacity(0.13), .clear],
                           center: .bottomTrailing, startRadius: 8, endRadius: 390)
        }.ignoresSafeArea().allowsHitTesting(false)
    }
}

struct GlassNavigationStack<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        NavigationStack {
            content().background { RoamBackdrop() }.toolbarBackground(.hidden, for: .navigationBar)
        }
        .tint(RoamStyle.aqua)
        .presentationBackground(RoamStyle.sea)
    }
}

struct GlassForm<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        Form { content().listRowBackground(Color.white.opacity(0.045)) }
            .scrollContentBackground(.hidden)
            .listSectionSpacing(.compact)
    }
}

struct GlassList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        List { content().listRowBackground(Color.white.opacity(0.055)) }
            .scrollContentBackground(.hidden)
            .listSectionSpacing(.compact)
    }
}

struct GlassShapePanel<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var opaque
    let shape: S
    func body(content: Content) -> some View {
        content.background {
            Group {
                if opaque { shape.fill(RoamStyle.panel) }
                else if #available(iOS 26, *) {
                    shape.fill(RoamStyle.sea.opacity(0.50))
                        .glassEffect(.clear.tint(RoamStyle.panel.opacity(0.35)), in: shape)
                } else {
                    shape.fill(.thinMaterial).overlay(shape.fill(RoamStyle.sea.opacity(0.54)))
                }
            }
            .overlay(shape.stroke(RoamStyle.rim, lineWidth: 0.8))
            .shadow(color: .black.opacity(0.18), radius: 10, y: 5)
            .allowsHitTesting(false)
        }
    }
}

struct RoamAction: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(RoamStyle.sea)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(LinearGradient(colors: [RoamStyle.aqua, MapControlPalette.glowingCyan],
                                       startPoint: .leading, endPoint: .trailing), in: Capsule())
            .opacity(enabled ? 1 : 0.5).scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}

struct RoamEntry: TextFieldStyle {
    func _body(configuration: TextField<Self._Label>) -> some View {
        configuration.padding(.horizontal, 14).frame(minHeight: 48)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(.white.opacity(0.10)))
    }
}

/// A small chart with contour lines and a waypoint trail shared by onboarding and profile screens.
struct RouteSignature: View {
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            Canvas { context, size in
                let w = size.width, h = size.height
                for index in -12...14 {
                    let d = CGFloat(index) * 11
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: d + h * 0.22))
                    line.addCurve(to: CGPoint(x: w, y: d - h * 0.25),
                                  control1: CGPoint(x: w * 0.54, y: d + h * 0.88),
                                  control2: CGPoint(x: w * 0.52, y: d - h * 0.72))
                    context.stroke(line, with: .color(RoamStyle.aqua.opacity(0.12)), lineWidth: 0.8)
                }
                let start = CGPoint(x: w * 0.18, y: h * 0.31)
                let end = CGPoint(x: w * 0.83, y: h * 0.22)
                var path = Path()
                path.move(to: start)
                path.addCurve(to: end, control1: CGPoint(x: w * 0.64, y: -h * 0.46),
                              control2: CGPoint(x: w * 0.57, y: h * 0.92))
                context.stroke(path, with: .color(RoamStyle.aqua), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 6]))
                for point in [start, end] {
                    let dot = CGRect(x: point.x - 5, y: point.y - 5, width: 10, height: 10)
                    context.fill(Path(ellipseIn: dot.insetBy(dx: -10, dy: -10)), with: .color(RoamStyle.aqua.opacity(0.14)))
                    context.fill(Path(ellipseIn: dot), with: .color(RoamStyle.aqua))
                }
            }.accessibilityHidden(true)
            HStack(spacing: 10) {
                Image(systemName: "location.north.fill").rotationEffect(.degrees(28))
                    .foregroundStyle(RoamStyle.sea).frame(width: 38, height: 38).background(RoamStyle.aqua, in: Circle())
                Text("Roam Control").font(.system(.title, design: .rounded, weight: .bold))
            }.padding(.bottom, 10)
        }.frame(height: 116).clipped()
    }
}
