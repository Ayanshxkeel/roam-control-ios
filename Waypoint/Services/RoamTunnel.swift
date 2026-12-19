import Combine
import Foundation
import NetworkExtension

/// Owns only the local tunnel bundled with this build. No other VPN profiles are changed.
@MainActor final class RoamTunnel: ObservableObject {
    static let shared = RoamTunnel()
    private static var providerID: String? {
        #if ROAM_LOCAL_TUNNEL && !targetEnvironment(simulator)
        guard let appID = Bundle.main.bundleIdentifier,
              let directory = Bundle.main.builtInPlugInsURL,
              let provider = Bundle(url: directory.appendingPathComponent("RoamLocalTunnel.appex")),
              provider.bundleIdentifier == appID + ".localtunnel" else { return nil }
        return provider.bundleIdentifier
        #else
        return nil
        #endif
    }
    static var isAvailable: Bool { providerID != nil }
    @Published private(set) var status: NEVPNStatus = .disconnected
    @Published private(set) var busy = false
    @Published private(set) var errorMessage: String?
    var isConnected: Bool { status == .connected }

    private var manager: NETunnelProviderManager?
    private var observation: NSObjectProtocol?
    private var revision = UUID()

    private init() {
        observation = NotificationCenter.default.addObserver(
            forName: .NEVPNStatusDidChange, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in self?.updateStatus() }
        }
    }

    private func updateStatus() {
        status = manager?.connection.status ?? .disconnected
        if isConnected { errorMessage = nil }
    }

    private func existingProfile(_ id: String) async throws -> NETunnelProviderManager? {
        let own = try await NETunnelProviderManager.loadAllFromPreferences().filter {
            ($0.protocolConfiguration as? NETunnelProviderProtocol)?.providerBundleIdentifier == id
        }
        return own.first { $0.connection.status == .connected } ?? own.first
    }

    func refresh() async {
        guard let id = Self.providerID, !busy else { return }
        let operation = UUID()
        revision = operation
        do {
            let profile = try await existingProfile(id)
            guard operation == revision else { return }
            manager = profile
            updateStatus()
        } catch {
            guard operation == revision else { return }
            errorMessage = "Couldn’t read the Roam VPN settings. " + error.localizedDescription
        }
    }

    /// Wait for an actual connected state, including after the initial iOS permission prompt.
    @discardableResult func connect() async -> Bool {
        guard let id = Self.providerID else {
            errorMessage = "This installation doesn’t include a signed local tunnel. Use a compatible external connection."
            return false
        }
        guard !busy else { return isConnected }
        busy = true
        defer { busy = false }
        errorMessage = nil
        let operation = UUID()
        revision = operation
        var startedHere = false
        do {
            let existing = try await existingProfile(id)
            try Task.checkCancellation()
            guard revision == operation else { return false }
            let profile = existing ?? NETunnelProviderManager()
            manager = profile
            updateStatus()
            if isConnected { return true }
            if status == .disconnecting {
                errorMessage = "Wait for the tunnel to disconnect, then try again."
                return false
            }
            if existing == nil || !profile.isEnabled {
                let configuration = NETunnelProviderProtocol()
                configuration.providerBundleIdentifier = id
                configuration.serverAddress = "10.7.0.1"
                configuration.includeAllNetworks = false
                profile.protocolConfiguration = configuration
                profile.localizedDescription = "Roam Control · Local connection"
                profile.isOnDemandEnabled = false
                profile.isEnabled = true
                try await profile.saveToPreferences()
                try await profile.loadFromPreferences()
            }
            try Task.checkCancellation()
            guard operation == revision else { return false }
            updateStatus()
            if status != .connecting && status != .connected && status != .reasserting {
                try profile.connection.startVPNTunnel()
                startedHere = true
            }
            let deadline = ContinuousClock.now.advanced(by: .seconds(15))
            var connecting = false
            repeat {
                try Task.checkCancellation()
                guard revision == operation else { return false }
                updateStatus()
                if isConnected { return true }
                if status == .invalid || (connecting && status == .disconnected) { break }
                if status == .connecting || status == .reasserting { connecting = true }
                try await Task.sleep(for: .milliseconds(250))
            } while ContinuousClock.now < deadline
            if startedHere { profile.connection.stopVPNTunnel() }
            errorMessage = "The local VPN didn’t connect. Check VPN permission and that both Roam Control and its extension were signed for Packet Tunnel."
        } catch {
            guard operation == revision else { return false }
            if startedHere { manager?.connection.stopVPNTunnel() }
            updateStatus()
            if !(error is CancellationError) {
                errorMessage = "Couldn’t start the local VPN. " + error.localizedDescription +
                    " Check the VPN permission and Packet Tunnel signing for this installation."
            }
        }
        return false
    }

    func disconnect() {
        revision = UUID()
        manager?.connection.stopVPNTunnel()
        errorMessage = nil
        updateStatus()
    }
}
