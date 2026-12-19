import SwiftUI
import NetworkExtension

@MainActor struct LocalTunnelPanel: View {
    @ObservedObject private var tunnel = RoamTunnel.shared
    @Environment(\.scenePhase) private var phase
    var canDisconnect = true

    private var stateLabel: String {
        if tunnel.busy { return "Connecting…" }
        switch tunnel.status {
        case .connected: return "Connected"
        case .connecting: return "Connecting…"
        case .reasserting: return "Reconnecting…"
        case .disconnecting: return "Disconnecting…"
        default: return "Disconnected"
        }
    }
    var body: some View {
        if RoamTunnel.isAvailable {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "point.3.connected.trianglepath.dotted")
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.cyan)
                        .frame(width: 38, height: 38)
                        .background(.cyan.opacity(0.12), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Local VPN").font(.headline)
                        Label(stateLabel, systemImage: tunnel.isConnected ? "checkmark.circle.fill" : "circle")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(tunnel.isConnected ? Color.cyan : .secondary)
                    }
                    Spacer(minLength: 4)
                    Button(tunnel.isConnected ? "Disconnect" : "Connect") {
                        if tunnel.isConnected { tunnel.disconnect() }
                        else { Task { await tunnel.connect() } }
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .disabled(tunnel.busy || tunnel.status == .disconnecting || (tunnel.isConnected && !canDisconnect))
                }
                Text("This connects Roam Control to this iPhone. Only the developer link uses the tunnel. Connecting may pause another VPN.")
                    .font(.footnote).foregroundStyle(.secondary)
                if let message = tunnel.errorMessage {
                    Text(message).font(.footnote).foregroundStyle(.orange).textSelection(.enabled)
                }
            }
            .padding(.vertical, 4)
            .task(id: phase) { if phase == .active { await tunnel.refresh() } }
        }
    }
}
