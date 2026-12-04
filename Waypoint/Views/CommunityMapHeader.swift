import SwiftUI

struct CommunityMapHeader: View {
    let joined: Bool
    let openCommunity: () -> Void
    var body: some View {
        Button(action: openCommunity) {
            Label("Community map", systemImage: joined ? "person.3.fill" : "person.badge.plus")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.85), radius: 3, y: 1)
                .frame(minHeight: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .accessibilityLabel(joined ? "Community map" : "Join Community map to see shared locations")
    }
}
