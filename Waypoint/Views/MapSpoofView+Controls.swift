import SwiftUI
import UIKit

extension MapSpoofView {
    var controls: some View {
        let favorite = try? JSONDecoder().decode(SelectedCoordinate.self, from: favoritePinData)
        let live = model.simulatedCoordinate != nil
        let coordinates = String(format: "%.5f, %.5f", selection.latitude, selection.longitude)
        return VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button { model.isSetupPresented = true } label: {
                    HStack(spacing: 6) {
                        Circle().fill(live ? .green : model.isReady ? RoamStyle.aqua : .orange)
                            .frame(width: 7, height: 7)
                        Text(live ? "Live" : model.isReady ? "Ready" : "Setup")
                            .font(.caption.bold())
                    }.padding(.horizontal, 10).padding(.vertical, 7)
                        .background(.white.opacity(0.08), in: Capsule())
                }.buttonStyle(.plain).accessibilityLabel("Open connection settings")
                VStack(alignment: .leading, spacing: 3) {
                    Text(favorite == selection ? (favoritePinName.isEmpty ? "Favorite pin" : favoritePinName) : "Selected pin")
                        .font(.subheadline.bold()).lineLimit(1)
                    Text(coordinates)
                        .font(.system(.caption, design: .monospaced, weight: .medium))
                        .foregroundStyle(.secondary).lineLimit(1).minimumScaleFactor(0.75)
                        .contentTransition(.numericText())
                }.contextMenu {
                    Button("Copy coordinates", systemImage: "doc.on.doc") { UIPasteboard.general.string = coordinates }
                }
                Spacer(minLength: 0)
                if isSearching { ProgressView() }
                Button {
                    if favorite != selection { favoritePinName = "" }
                    favoritePinData = favorite == selection ? Data() : ((try? JSONEncoder().encode(selection)) ?? Data())
                } label: {
                    Image(systemName: favorite == selection ? "star.fill" : "star")
                        .foregroundStyle(favorite == selection ? Color.yellow : Color.white)
                        .frame(width: 44, height: 44)
                }.accessibilityLabel("Toggle favorite pin")
            }
            HStack(spacing: 8) {
                Button {
                    searchFocused = false
                    isRoutePlannerExpanded = true
                } label: {
                    Label("Route", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                        .font(.subheadline.bold()).frame(minHeight: 46).padding(.horizontal, 14)
                        .background(.white.opacity(0.10), in: Capsule())
                }.buttonStyle(.plain).accessibilityLabel("Route planning")
                Button {
                    pendingSpoofCoordinate = selection
                    approvedSafetyDestination = false
                    safetyDestinationPresented = true
                } label: {
                    Label(primaryButtonTitle, systemImage: primaryButtonSymbol)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(RoamAction())
                .lineLimit(2).minimumScaleFactor(0.8)
                .disabled(
                    model.isChangingSimulation ||
                    model.isPreparing ||
                    (model.simulatedCoordinate == nil && !hasUsableConnection) ||
                    model.areLocationWritesPausedForCellularHandoff ||
                    model.isCellularLaunchRunning
                )

                if model.simulatedCoordinate != nil {
                    Button(role: .destructive) {
                        Task { await model.stopSimulation() }
                    } label: {
                        Label("Stop", systemImage: "location.slash.fill")
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                    .controlSize(.regular)
                    .disabled(model.isChangingSimulation || model.isCellularLaunchRunning)
                }
            }

            if model.simulatedCoordinate != nil {
                cellularHandoffControl

                Text("Keepalive is \(model.backgroundKeepAliveEnabled ? "on" : "off"). Stop requests real GPS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 6)
        .tint(MapControlPalette.glowingCyan)
        .modifier(ClearGlassPanel(cornerRadius: 24))
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }

    @ViewBuilder
    private var cellularHandoffControl: some View {
        switch model.cellularHandoffState {
        case .idle:
            Button {
                isCellularHandoffConfirmationPresented = true
            } label: {
                Label("Switch to mobile data", systemImage: "antenna.radiowaves.left.and.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .disabled(model.isChangingSimulation)

        case .arming:
            HStack(spacing: 12) {
                ProgressView()

                VStack(alignment: .leading, spacing: 2) {
                    Text("Preparing the retained session…")
                        .font(.subheadline.weight(.semibold))
                    Text("Keep Airplane Mode on and Wi-Fi off")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Button("Cancel") {
                    model.cancelCellularHandoff()
                }
                .buttonStyle(.borderless)
            }

        case .waiting(let secondsRemaining):
            HStack(spacing: 12) {
                ProgressView()

                VStack(alignment: .leading, spacing: 2) {
                    Text("Turn Airplane Mode off now")
                        .font(.subheadline.weight(.semibold))
                    Text("Keep Wi-Fi off • up to \(secondsRemaining)s")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)

                Button("Cancel") {
                    model.cancelCellularHandoff()
                }
                .buttonStyle(.borderless)
            }

        case .verifying:
            HStack(spacing: 12) {
                ProgressView()
                Text("Checking the retained developer session…")
                    .font(.subheadline.weight(.medium))
                Spacer(minLength: 0)
            }

        case .succeeded:
            Label("Cellular-only handoff passed", systemImage: "checkmark.circle.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.green)
                .frame(maxWidth: .infinity, alignment: .leading)

        case .failed(let message):
            VStack(alignment: .leading, spacing: 8) {
                Label(message, systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.caption)
                    .foregroundStyle(.orange)

                Button("Try cellular handoff again") {
                    isCellularHandoffConfirmationPresented = true
                }
                .buttonStyle(.bordered)

                Button("Resume normal keepalive") {
                    isKeepaliveResumeConfirmationPresented = true
                }
                .buttonStyle(.bordered)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var primaryButtonTitle: String {
        if model.simulatedCoordinate != nil { return "Move here" }
        switch pathMonitor.activeConnection {
        case .wifi:
            return "Start location"
        case .cellular:
            return "Start on data"
        case .unknown:
            return "Checking connection…"
        case .offline:
            return "No connection"
        }
    }

    private var primaryButtonSymbol: String {
        if model.simulatedCoordinate != nil { return "mappin.and.ellipse" }
        switch pathMonitor.activeConnection {
        case .wifi:
            return "location.fill"
        case .cellular:
            return "antenna.radiowaves.left.and.right"
        case .unknown:
            return "network"
        case .offline:
            return "wifi.slash"
        }
    }

    private var hasUsableConnection: Bool {
        switch pathMonitor.activeConnection {
        case .wifi, .cellular:
            return true
        case .unknown, .offline:
            return false
        }
    }
}
