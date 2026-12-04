import SwiftUI

struct CommunityMapHeader: View {
    let communitySelected: Bool
    let selectRegular: () -> Void
    let selectCommunity: () -> Void
    var body: some View {
        HStack(spacing: 4) {
            tab("Regular map", selected: !communitySelected, action: selectRegular)
            tab("Community map", selected: communitySelected, action: selectCommunity)
        }
        .padding(.horizontal, 8)
        .modifier(ClearGlassPanel(cornerRadius: 24))
        .frame(maxWidth: 290)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Map views")
    }
    private func tab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Text(title).font(.system(size: 13, weight: selected ? .bold : .medium))
                    .foregroundStyle(selected ? Color.primary : Color.secondary)
                Capsule().fill(selected ? MapControlPalette.glowingCyan : Color.clear).frame(width: 22, height: 3)
            }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
        }.buttonStyle(.plain)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
