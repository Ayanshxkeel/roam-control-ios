import Foundation
import UIKit

extension AppModel {
    func refreshLocalState() {
        refreshLocalDevVPNAvailability()
        refreshSideStoreAvailability()
        refreshDisconnectAlertSettings()
        pairingState = PairingFileStore.exists ? .ready : .required

        if SimulationNotificationMonitor.shared.consumeStaleSessionMarker() {
            publishSimulationEvent(.connectionLost)
            presentError(
                title: "Previous Spoof Session Ended",
                message: "Roam Control was closed while spoofing. The developer connection is no longer being maintained, so verify your location before continuing."
            )
        }

        if !PairingFileStore.exists {
            tunnelState = .required
            developerImageState = .required
        }
    }

    func setDisconnectAlertsEnabled(_ enabled: Bool) {
        let operationID = UUID()
        notificationSettingsOperationID = operationID
        hasStoredDisconnectAlertsPreference = true
        disconnectAlertsPreference = enabled
        UserDefaults.standard.set(enabled, forKey: Self.disconnectAlertsKey)

        guard enabled else {
            disconnectAlertsEnabled = false
            disconnectAlertsDenied = false
            isUpdatingDisconnectAlerts = false
            SimulationNotificationMonitor.shared.setAlertsEnabled(false)
            notificationSettingsOperationID = nil
            return
        }

        isUpdatingDisconnectAlerts = true
        Task { [weak self] in
            guard let self else { return }
            let authorization = await SimulationNotificationMonitor.shared.requestAuthorization()
            applyDisconnectAlertAuthorization(authorization, operationID: operationID)
        }
    }

    func checkLocalDevVPNInstallation() {
        continueGuidedLaunchAfterLocalDevVPNIfNeeded()
    }

    func refreshLocalDevVPNAvailability() {
        if RoamTunnel.integrated || LocalPairingEndpoint.hasLocalLink {
            isLocalDevVPNInstalled = true
            return
        }
        guard let url = localDevVPNEnableURL() else {
            isLocalDevVPNInstalled = false
            return
        }
        isLocalDevVPNInstalled = UIApplication.shared.canOpenURL(url)
    }

    private func refreshSideStoreAvailability() {
        guard let url = sideStorePairingURL() else {
            isSideStoreAvailable = false
            return
        }
        isSideStoreAvailable = !RoamTunnel.integrated && UIApplication.shared.canOpenURL(url)
    }

    func sideStorePairingURL() -> URL? {
        var components = URLComponents()
        components.scheme = "sidestore"
        components.host = "pairing"
        components.queryItems = [URLQueryItem(name: "urlname", value: Self.pairingCallbackScheme)]
        return components.url
    }

    func localDevVPNEnableURL() -> URL? {
        var components = URLComponents()
        components.scheme = "localdevvpn"
        components.host = "enable"
        components.queryItems = [
            URLQueryItem(name: "scheme", value: Self.pairingCallbackScheme)
        ]
        return components.url
    }


    private func refreshDisconnectAlertSettings() {
        let operationID = UUID()
        notificationSettingsOperationID = operationID
        isUpdatingDisconnectAlerts = true

        Task { [weak self] in
            guard let self else { return }
            let authorization = await SimulationNotificationMonitor.shared.authorizationState()
            guard notificationSettingsOperationID == operationID else { return }

            if !hasStoredDisconnectAlertsPreference {
                hasStoredDisconnectAlertsPreference = true
                disconnectAlertsPreference = authorization == .authorized
                UserDefaults.standard.set(disconnectAlertsPreference, forKey: Self.disconnectAlertsKey)
            }

            applyDisconnectAlertAuthorization(authorization, operationID: operationID)
        }
    }

    private func applyDisconnectAlertAuthorization(
        _ authorization: SimulationNotificationAuthorization,
        operationID: UUID
    ) {
        guard notificationSettingsOperationID == operationID else { return }

        let enabled = disconnectAlertsPreference && authorization == .authorized
        disconnectAlertsEnabled = enabled
        disconnectAlertsDenied = disconnectAlertsPreference && authorization == .denied
        isUpdatingDisconnectAlerts = false
        notificationSettingsOperationID = nil
        SimulationNotificationMonitor.shared.setAlertsEnabled(enabled)
    }

    func applicationBecameActive() {
        isApplicationActive = true
        refreshLocalDevVPNAvailability()
        refreshSideStoreAvailability()
        refreshDisconnectAlertSettings()
        if isLocalDevVPNInstalled,
           case .needsLocalDevVPN = cellularLaunchState {
            continueGuidedLaunchAfterLocalDevVPNIfNeeded()
        }
        if case .openingLocalDevVPN = cellularLaunchState,
           didLeaveForLocalDevVPN {
            localDevVPNDidReturn()
        }
        guard cellularLaunchOperationID == nil else { return }
        if simulatedCoordinate == nil, !isPreparing, isReady, !LocalPairingEndpoint.hasLocalLink {
            invalidateConnectionReadiness()
        }
        guard !cellularHandoffState.pausesLocationWrites else { return }
        guard simulatedCoordinate != nil,
              let sessionID = simulationSessionID else { return }

        Task {
            guard simulationSessionID == sessionID, !isChangingSimulation,
                  let latest = simulatedCoordinate else { return }
            do {
                try await bridge.setLocation(latest)
                guard simulationSessionID == sessionID else { return }
                SimulationNotificationMonitor.shared.recordHeartbeat(for: sessionID)
            } catch {
                guard simulationSessionID == sessionID else { return }
                simulationConnectionFailed(error, notificationSessionID: sessionID)
            }
        }
    }

    func applicationBecameInactive() {
        isApplicationActive = false
        if !RoamTunnel.integrated, case .openingLocalDevVPN = cellularLaunchState {
            didLeaveForLocalDevVPN = true
        }
    }
}

