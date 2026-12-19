import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SetupView: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject private var localVPN = RoamTunnel.shared
    @ObservedObject private var network = CellularPathMonitor.shared
    @Environment(\.dismiss) private var dismiss
    @AppStorage("favoritePin") private var favoritePinData = Data()
    @AppStorage("favoritePinName") private var favoritePinName = ""
    @State private var showUpdates = false
    @State private var clearFavorite = false
    @State private var isChoosingPairingFile = false
    @State private var isSideStoreConfirmationPresented = false

    private let localDevVPNAppStoreURL = URL(string: "https://github.com/Ayanshxkeel/roam-control-ios/blob/main/docs/CONNECTION.md")!

    private let pairingTypes: [UTType] = [
        UTType(filenameExtension: "mobiledevicepairing", conformingTo: .data)!,
        UTType(filenameExtension: "mobiledevicepair", conformingTo: .data)!,
        .propertyList,
        .data
    ]

    var body: some View {
        GlassList {
            Section("Device connection") {
                Group {
                    switch network.activeConnection {
                    case .wifi:
                        Label("Wi-Fi · Test with the cable unplugged", systemImage: "wifi")
                    case .cellular:
                        Label("Mobile data · Start from the map and follow the Airplane Mode prompts. Test initial setup on Wi-Fi.", systemImage: "antenna.radiowaves.left.and.right")
                    case .offline:
                        Label("Offline · Reconnect before setup", systemImage: "wifi.slash")
                    case .unknown:
                        Label("Checking network…", systemImage: "network")
                    }
                }.font(.footnote).foregroundStyle(.secondary)
                if let issue = RoamTunnel.installationIssue {
                    Label(issue, systemImage: "exclamationmark.triangle").foregroundStyle(.orange)
                } else if RoamTunnel.integrated {
                    LocalTunnelPanel(canDisconnect: model.simulatedCoordinate == nil && !model.isPreparing && !model.isCellularLaunchRunning)
                } else {
                    Label("External local VPN", systemImage: "network")
                    Text("Connect a compatible local tunnel first. If you used LocalDevVPN before, check your App Store purchases.").font(.footnote).foregroundStyle(.secondary)
                }
                PairingOptions()
                    .disabled(model.isPreparing || model.simulatedCoordinate != nil || model.isCellularLaunchRunning)
                Button {
                    Task { await model.prepareDevice() }
                } label: {
                    Label("Test connection", systemImage: "waveform.path.ecg")
                }.disabled(model.isPreparing || localVPN.busy || localVPN.status == .disconnecting ||
                    RoamTunnel.installationIssue != nil || model.simulatedCoordinate != nil || model.isCellularLaunchRunning)
                if model.isPreparing { ProgressView(model.preparationMessage) }
                else if model.isReady && localDevVPNState.isReady { Label("Device ready", systemImage: "checkmark.circle.fill").foregroundStyle(RoamStyle.aqua) }
                if let issue = model.connectionIssue {
                    Text(issue).font(.footnote).foregroundStyle(.orange).textSelection(.enabled)
                }
                Link("Connection guide", destination: localDevVPNAppStoreURL)
            }
            Section("Safety & recovery") {
                NavigationLink("Emergency contact & restore") { EmergencyContactView() }
                Text(RoamTunnel.integrated
                    ? "Use your private installation link for updates. This iPhone must be registered and both Roam Control and its VPN must be signed. Keep your pairing file private."
                    : "If iOS says Roam Control is no longer available, refresh its signing in SideStore, or reinstall over the existing app using the same Apple Account.").font(.caption).foregroundStyle(.secondary)
            }
            if !favoritePinData.isEmpty {
                Section("Saved location") {
                    TextField("Favorite name", text: $favoritePinName)
                    Button("Remove favorite", role: .destructive) { clearFavorite = true }
                        .confirmationDialog("Remove favorite?", isPresented: $clearFavorite) {
                            Button("Remove favorite", role: .destructive) {
                                favoritePinData = Data()
                                favoritePinName = ""
                            }
                        }
                }
            }
            Section {
                setupRow(
                    title: "Pairing Record",
                    detail: pairingDetail,
                    state: model.pairingState
                )
                setupRow(
                    title: "Local VPN link",
                    detail: tunnelDetail,
                    state: localDevVPNState
                )
                setupRow(
                    title: "Developer Support",
                    detail: developerImageDetail,
                    state: model.developerImageState
                )
            } header: {
                Text("Status")
            }

            Section {
                Group {
                    if model.isSideStoreAvailable {
                        Menu {
                            Button {
                                isChoosingPairingFile = true
                            } label: {
                                Label("Choose Pairing File", systemImage: "folder")
                            }

                            Button {
                                isSideStoreConfirmationPresented = true
                            } label: {
                                Label("Import with SideStore", systemImage: "arrow.up.forward.app")
                            }
                        } label: {
                            pairingImportLabel
                        }
                    } else {
                        Button {
                            isChoosingPairingFile = true
                        } label: {
                            pairingImportLabel
                        }
                    }
                }
                .disabled(model.isPreparing || model.simulatedCoordinate != nil)

            } header: {
                Text("Device Setup")
            } footer: {
                Text(model.isSideStoreAvailable ? "Files is recommended. SideStore is optional." : "Import a pairing record created for this iPhone.")
            }

            Section {
                Toggle(
                    "Notify If Spoof Stops",
                    isOn: Binding(
                        get: { model.disconnectAlertsEnabled },
                        set: { model.setDisconnectAlertsEnabled($0) }
                    )
                )
                .disabled(model.isUpdatingDisconnectAlerts)

                if model.disconnectAlertsDenied {
                    Link(destination: URL(string: UIApplication.openNotificationSettingsURLString)!) {
                        Label("Open Notification Settings", systemImage: "bell.badge")
                    }
                }
            } header: {
                Text("Alerts")
            } footer: {
                Text("Warns you if Roam Control can no longer confirm the spoof.")
            }

            Section {
                Toggle("Keep Spoof Active", isOn: $model.backgroundKeepAliveEnabled)
            } header: {
                Text("Background")
            } footer: {
                Text("Helps maintain the spoof when you switch apps. Uses more battery.")
            }

            Section("About") {
                LabeledContent("Roam Control", value: "Build " + (Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"))
                Button("Updates & support") { showUpdates = true }
            }
            Section {
                Button("Reset Support Files", role: .destructive) {
                    model.resetDeveloperImage()
                }
                .disabled(model.isPreparing || model.simulatedCoordinate != nil)
            } header: {
                Text("Troubleshooting")
            } footer: {
                Text("Use this only if device preparation keeps failing.")
            }
        }
        .sheet(isPresented: $showUpdates) { SocialUpdatesView { showUpdates = false } }
        .onAppear { model.refreshLocalDevVPNAvailability() }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") { dismiss() }
            }
        }
        .fileImporter(
            isPresented: $isChoosingPairingFile,
            allowedContentTypes: pairingTypes,
            allowsMultipleSelection: false,
            onCompletion: model.importPairingFile
        )
        .confirmationDialog(
            "Import with SideStore?",
            isPresented: $isSideStoreConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Open SideStore") {
                model.requestPairingFromSideStore()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("SideStore passes the pairing record through a callback URL that may appear in its logs. Use Choose Pairing File for better privacy.")
        }
    }

    private var pairingImportLabel: some View {
        Label(
            model.pairingState.isReady ? "Replace Pairing Record" : "Import Pairing Record",
            systemImage: "doc.badge.plus"
        )
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(.interaction, Rectangle())
    }

    private var pairingDetail: String {
        detail(for: model.pairingState, ready: "Imported", required: "Missing")
    }

    private var tunnelDetail: String {
        detail(for: localDevVPNState, ready: "Connected", required: "Ready to connect")
    }

    private var localDevVPNState: SetupCheckState {
        if let issue = RoamTunnel.installationIssue { return .failed(issue) }
        if model.tunnelState.isReady && !LocalPairingEndpoint.hasLocalLink { return .required }
        return model.isLocalDevVPNInstalled ? model.tunnelState : .failed("Not installed")
    }

    private var developerImageDetail: String {
        detail(for: model.developerImageState, ready: "Ready", required: "Not checked")
    }

    private func detail(for state: SetupCheckState, ready: String, required: String) -> String {
        switch state {
        case .required: return required
        case .checking: return "Checking…"
        case .ready: return ready
        case .failed(let message): return message
        }
    }

    private func setupRow(title: String, detail: String, state: SetupCheckState) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol(for: state))
                .foregroundStyle(color(for: state))
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
            }
        }
        .padding(.vertical, 2)
    }

    private func symbol(for state: SetupCheckState) -> String {
        switch state {
        case .required: return "circle"
        case .checking: return "arrow.triangle.2.circlepath"
        case .ready: return "checkmark.circle.fill"
        case .failed: return "exclamationmark.triangle.fill"
        }
    }

    private func color(for state: SetupCheckState) -> Color {
        switch state {
        case .required: return .secondary
        case .checking: return .blue
        case .ready: return .green
        case .failed: return .orange
        }
    }
}
