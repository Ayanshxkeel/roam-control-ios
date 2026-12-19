import SwiftUI

struct PairingOptions: View {
    @AppStorage(LocalPairingEndpoint.overrideKey) private var overridePort = 0
    @State private var input = ""
    var body: some View {
        DisclosureGroup {
            Text("Auto finds this phone’s pairing port on the local network. Use a manual port only if you know the one your phone advertises.")
                .font(.footnote).foregroundStyle(.secondary)
            TextField("49152–65535", text: $input)
                .keyboardType(.numberPad)
                .onAppear { input = overridePort == 0 ? "" : String(overridePort) }
            HStack {
                Button("Use port") { overridePort = Int(input) ?? 0 }
                    .disabled(LocalPairingEndpoint.valid(Int(input) ?? 0) == nil)
                Spacer()
                Button("Use automatic") { overridePort = 0; input = "" }
            }.buttonStyle(.borderless)
        } label: {
            LabeledContent("Pairing port", value: overridePort == 0 ? "Auto" : String(overridePort))
        }
    }
}
