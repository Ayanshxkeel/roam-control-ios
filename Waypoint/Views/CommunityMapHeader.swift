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
        .padding(3)
        .modifier(ClearGlassPanel(cornerRadius: 25))
        .frame(maxWidth: 254)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Map views")
    }
    private func tab(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title == "Regular map" ? "Regular" : "Community", systemImage: title == "Regular map" ? "map.fill" : "person.2.fill")
                .font(.system(.caption, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(selected ? RoamStyle.sea : Color.white)
                .frame(maxWidth: .infinity, minHeight: 38)
                .background(selected ? RoamStyle.aqua : .clear, in: Capsule())
                .contentShape(Rectangle())
                .accessibilityLabel(title)
        }.buttonStyle(.plain)
        .accessibilityValue(selected ? "Selected" : "Not selected")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
