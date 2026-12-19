import Foundation

extension AppModel {
    func prepareDevice() async {
        guard !isPreparing else { return }
        guard cellularLaunchOperationID == nil else { return }
        guard simulatedCoordinate == nil else {
            presentError(title: "Spoof Is Active", message: "Stop spoofing before reconnecting or preparing the device.")
            return
        }

        connectionIssue = nil
        do {
            try await prepareDeviceCore()
        } catch {
            await recordPreparationFailure(error)
            if !isSetupPresented { presentError(title: "Device Preparation Failed", error: error) }
        }
    }

    func showError(title: String, error: Error) {
        presentError(title: title, error: error)
    }

    func resetDeveloperImage() {
        guard simulatedCoordinate == nil,
              cellularLaunchOperationID == nil,
              !isPreparing else { return }
        isPreparing = true
        Task {
            defer { isPreparing = false }
            await bridge.disconnect()
            do {
                try DeveloperImageStore.removeAll()
                tunnelState = .required
                developerImageState = .required
                preparationMessage = "Developer image files removed"
            } catch {
                presentError(title: "Could Not Reset Developer Image", error: error)
            }
        }
    }


    func prepareDeviceCore(stagedPort: UInt16? = nil) async throws {
        guard !isPreparing else {
            throw DeviceBridgeError.message("Device preparation is already running.")
        }
        guard PairingFileStore.exists else {
            pairingState = .required
            throw DeviceBridgeError.message("Import this iPhone’s pairing record first.")
        }

        isPreparing = true
        defer { isPreparing = false }

        connectionIssue = nil
        pairingState = .ready
        tunnelState = .checking
        developerImageState = .required
        if let issue = RoamTunnel.installationIssue { throw DeviceBridgeError.message(issue) }
        if WirelessLaunch.link(active: LocalPairingEndpoint.hasLocalLink, embedded: RoamTunnel.integrated) == .builtIn {
            preparationMessage = "Starting the local VPN…"
            let tunnel = RoamTunnel.shared
            guard await tunnel.connect() else {
                try Task.checkCancellation()
                throw DeviceBridgeError.message(tunnel.errorMessage ?? "Connect the local VPN in Settings.")
            }
        }
        try Task.checkCancellation()
        guard LocalPairingEndpoint.hasLocalLink else {
            throw DeviceBridgeError.message("Local VPN link missing. Connect the local VPN and use its default device address 10.7.1.1 and tunnel address 10.7.0.1.")
        }
        preparationMessage = "Finding this iPhone’s pairing service…"
        let port: UInt16
        if let stagedPort { port = stagedPort }
        else { port = try await PairingPortLookup().resolve() }
        try Task.checkCancellation()
        preparationMessage = "Connecting on port \(port)…"
        do {
            try await bridge.connect(pairingFile: PairingFileStore.fileURL, port: port)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            let details = error.localizedDescription
            if details.localizedCaseInsensitiveContains("plist") || details.contains("public_key") {
                pairingState = .failed("Check pairing record")
                throw DeviceBridgeError.message("Pairing failed on port \(port). Check the pairing port in Settings. Import a new pairing file from this iPhone if the record is old or invalid.")
            }
            throw DeviceBridgeError.message("Couldn’t reach this iPhone on port \(port). Check the local VPN, Local Network permission and Developer Mode. Unlock the phone before retrying.\n\n\(details)")
        }
        try Task.checkCancellation()
        tunnelState = .ready
        developerImageState = .checking
        preparationMessage = "Checking the developer image…"

        if try await bridge.isDeveloperImageMounted() {
            try Task.checkCancellation()
            developerImageState = .ready
            preparationMessage = "Device ready"
            return
        }

        if stagedPort != nil && DeveloperImageStore.artifacts.contains(where: { !DeveloperImageStore.isPresent($0) }) {
            throw DeviceBridgeError.message("The developer image is not mounted. Turn off Airplane Mode, connect to Wi-Fi and use Settings → Test connection once before starting on mobile data.")
        }

        for artifact in DeveloperImageStore.artifacts where !DeveloperImageStore.isPresent(artifact) {
            preparationMessage = "Downloading \(artifact.label)…"
            try await DeveloperImageStore.download(artifact)
            try Task.checkCancellation()
        }

        preparationMessage = "Mounting the developer image…"
        do {
            try await bridge.mountDeveloperImage(DeveloperImageStore.paths)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            if stagedPort != nil {
                throw DeviceBridgeError.message("Developer support needs an online check. Turn off Airplane Mode, connect to Wi-Fi and tap Test connection, then retry mobile data.\n\n\(error.localizedDescription)")
            }
            throw error
        }
        try Task.checkCancellation()

        guard try await bridge.isDeveloperImageMounted() else {
            throw DeviceBridgeError.message("The mount request finished, but iOS did not report a mounted developer image.")
        }

        developerImageState = .ready
        preparationMessage = "Device ready"
    }

    func recordPreparationFailure(_ error: Error) async {
        connectionIssue = error.localizedDescription
        await bridge.disconnect()
        if !tunnelState.isReady {
            tunnelState = .failed(error.localizedDescription)
        } else {
            tunnelState = .required
            developerImageState = .failed(error.localizedDescription)
        }
        preparationMessage = "Setup needs attention"
    }
}

