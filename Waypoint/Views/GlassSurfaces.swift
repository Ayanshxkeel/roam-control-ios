import SwiftUI

/// Shared transparent surfaces keep sheets and scroll containers from adding opaque backgrounds.
struct GlassNavigationStack<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        NavigationStack {
            content()
                .background {
                    Color.clear.modifier(GlassShapePanel(shape: Rectangle())).ignoresSafeArea()
                }
                .toolbarBackground(.hidden, for: .navigationBar)
        }
        .presentationBackground(.ultraThinMaterial)
    }
}

struct GlassForm<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        Form { content().listRowBackground(Color.clear) }
            .scrollContentBackground(.hidden)
    }
}

struct GlassList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    var body: some View {
        List { content().listRowBackground(Color.clear) }
            .scrollContentBackground(.hidden)
    }
}

struct GlassShapePanel<S: Shape>: ViewModifier {
    let shape: S
    @ViewBuilder func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.clear, in: shape)
        } else {
            content.background(.ultraThinMaterial, in: shape)
        }
    }
}
