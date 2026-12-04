import SwiftUI

/// Moves just the notice: no glass opacity animation or animated map-layout transaction.
struct SwipeDismissBanner<Content: View>: View {
    let onDismiss: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var offset: CGFloat = 0
    @State private var height: CGFloat = 80
    @State private var exiting = false
    @State private var removal: Task<Void, Never>?

    var body: some View {
        content()
            .background { GeometryReader { proxy in Color.clear.preference(key: BannerHeightKey.self, value: proxy.size.height) } }
            .onPreferenceChange(BannerHeightKey.self) { height = $0 }
            .offset(y: offset)
            .contentShape(Rectangle())
            .allowsHitTesting(!exiting)
            .simultaneousGesture(
                DragGesture(minimumDistance: 8, coordinateSpace: .global)
                    .onChanged { value in
                        guard !exiting, abs(value.translation.height) > abs(value.translation.width) else { return }
                        offset = BannerSwipe.dragOffset(y: value.translation.height)
                    }
                    .onEnded { value in
                        guard !exiting else { return }
                        if BannerSwipe.shouldDismiss(x: value.translation.width, y: value.translation.height, predictedY: value.predictedEndTranslation.height) { dismiss() }
                        else { withAnimation(.spring(response: 0.28, dampingFraction: 0.88)) { offset = 0 } }
                    }
            )
            .accessibilityAction(named: "Dismiss notice") { dismiss() }
            .onAppear {
                removal?.cancel(); removal = nil
                var transaction = Transaction(animation: nil)
                transaction.disablesAnimations = true
                withTransaction(transaction) { offset = 0; exiting = false }
            }
            .onDisappear { removal?.cancel() }
    }
    private func removeWithoutLayoutAnimation() {
        var transaction = Transaction(animation: nil)
        transaction.disablesAnimations = true
        withTransaction(transaction) { onDismiss() }
    }
    private func dismiss() {
        guard !exiting else { return }
        exiting = true
        if reduceMotion { removeWithoutLayoutAnimation(); return }
        withAnimation(.easeOut(duration: BannerSwipe.animationSeconds)) {
            offset = BannerSwipe.exitOffset(height: height)
        }
        removal = Task { @MainActor in
            do { try await Task.sleep(for: .seconds(BannerSwipe.animationSeconds)) } catch { return }
            guard !Task.isCancelled else { return }
            removeWithoutLayoutAnimation()
        }
    }
}

private struct BannerHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 80
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Frosted glass stays translucent while moving without a native glass morph/fade pass.
struct NotificationGlassPanel: ViewModifier {
    var cornerRadius: CGFloat = 16
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(.white.opacity(0.18), lineWidth: 0.5).allowsHitTesting(false))
    }
}
