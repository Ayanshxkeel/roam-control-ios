import Foundation
import UIKit

extension AppModel {
    func startSimulation(at coordinate: SelectedCoordinate) async {
        _ = await startSimulationSession(at: coordinate)
    }

    func startSimulationSession(at coordinate: SelectedCoordinate) async -> UUID? {
        let generation = simulationGeneration
        guard cellularLaunchOperationID == nil, !stopCoordinator.isRunning else { return nil }
        guard !Task.isCancelled else { return nil }
        guard coordinate.isValid else {
            presentError(title: "Invalid Location", message: "Choose a valid point on the map.")
            return nil
        }

        if WirelessLaunch.needsGuide(path: CellularPathMonitor.shared.activeConnection,
                                     live: simulationSessionID != nil,
                                     ready: isReady, linked: LocalPairingEndpoint.hasLocalLink) {
            beginAdaptiveLaunch(at: coordinate)
            guard let id = cellularLaunchOperationID else { return nil }
            let result = await guidedSession.wait(for: id) { [weak self] in
                guard let self, self.cellularLaunchOperationID == id else { return }
                if self.canCancelCellularLaunch { self.cancelCellularLaunch() }
                else { self.closeCellularLaunch() }
            }
            guard let result, simulationSessionID == result else { return nil }
            if Task.isCancelled || generation != simulationGeneration {
                await stopSimulation(expectedSession: result)
                return nil
            }
            return result
        }
        guard !Task.isCancelled, generation == simulationGeneration, !stopCoordinator.isRunning else { return nil }
        guard isReady else {
            isSetupPresented = true
            return nil
        }

        guard !isChangingSimulation else { return nil }
        if simulatedCoordinate == nil {
            if case .failed = cellularHandoffState {
                cancelCellularHandoffWork(resetState: true)
            }
        }
        guard !cellularHandoffState.pausesLocationWrites else { return nil }

        let previousCoordinate = simulatedCoordinate
        let previousSessionID = simulationSessionID

        if previousCoordinate == nil {
            cancelCellularHandoffWork(resetState: true)
        }

        isChangingSimulation = true
        resendTask?.cancel()
        resendTask = nil
        simulationSessionID = nil

        var createdSession: UUID?
        do {
            try await bridge.setLocation(coordinate)
            guard !Task.isCancelled, generation == simulationGeneration, !stopCoordinator.isRunning else {
                try await bridge.clearLocation()
                if let previousSessionID { SimulationNotificationMonitor.shared.endSession(previousSessionID) }
                simulationSessionID = nil; simulatedCoordinate = nil
                BackgroundKeepAlive.shared.stop(); UIApplication.shared.isIdleTimerDisabled = false
                isChangingSimulation = false
                return nil
            }

            if let previousSessionID {
                SimulationNotificationMonitor.shared.endSession(previousSessionID)
            }

            let sessionID = UUID()
            simulationSessionID = sessionID
            simulatedCoordinate = coordinate
            rememberSimulatedLocation(coordinate)
            UIApplication.shared.isIdleTimerDisabled = true
            SimulationNotificationMonitor.shared.beginSession(sessionID)

            if backgroundKeepAliveEnabled {
                do {
                    try BackgroundKeepAlive.shared.start()
                } catch {
                    presentError(
                        title: "Background Keepalive Unavailable",
                        message: "The location was set, but background reliability may be reduced.\n\n\(error.localizedDescription)"
                    )
                }
            }
            beginResendLoop(for: sessionID)
            publishSimulationEvent(previousCoordinate == nil ? .started : .moved, coordinate: coordinate)
            createdSession = sessionID
        } catch is CancellationError {
            simulationSessionID = previousSessionID; simulatedCoordinate = previousCoordinate
            if generation != simulationGeneration {
                isChangingSimulation = false
                await stopSimulation(expectedSession: previousSessionID)
                return nil
            }
            if let previousSessionID { beginResendLoop(for: previousSessionID) }
        } catch {
            if previousCoordinate != nil, let previousSessionID {
                simulationConnectionFailed(
                    error,
                    notificationSessionID: previousSessionID,
                    requireCurrentSession: false
                )
            } else {
                invalidateConnectionReadiness()
                isSetupPresented = true
                presentError(title: "Location Simulation Failed", error: error)
            }
        }
        isChangingSimulation = false
        return createdSession
    }

    func updateRoutePosition(_ coordinate: SelectedCoordinate, session: UUID) async -> Bool {
        let generation = simulationGeneration
        guard simulationSessionID == session, !isChangingSimulation, !stopCoordinator.isRunning,
              !cellularHandoffState.pausesLocationWrites else { return false }
        resendTask?.cancel()
        resendTask = nil
        isChangingSimulation = true
        defer { isChangingSimulation = false }
        do {
            try await bridge.setLocation(coordinate)
            guard generation == simulationGeneration, simulationSessionID == session, !stopCoordinator.isRunning else {
                // A native call cannot be interrupted. If Stop timed out while it was running,
                // restore as soon as that late write completes instead of reviving playback.
                isChangingSimulation = false
                if simulationSessionID == session { await stopSimulation(expectedSession: session) }
                return false
            }
            simulatedCoordinate = coordinate
            SimulationNotificationMonitor.shared.recordHeartbeat(for: session)
            return true
        } catch is CancellationError {
            return false // Playback cleanup will hold or restore the still-valid session.
        } catch {
            simulationConnectionFailed(error, notificationSessionID: session)
            return false
        }
    }

    func stopSimulation(expectedSession: UUID? = nil) async {
        if let expectedSession, simulationSessionID != expectedSession { return }
        guard cellularLaunchOperationID == nil else { return }
        await stopCoordinator.run { [self] in
            simulationGeneration = UUID()
            resendTask?.cancel(); resendTask = nil
            await performStopSimulation(expectedSession: expectedSession)
        }
    }

    private func performStopSimulation(expectedSession: UUID?) async {
        let idle = await SimulationStopGate.waitUntilIdle { self.isChangingSimulation || self.isStoppingSimulation }
        guard idle else {
            presentError(title: "Restore Is Still Waiting", message: "A device operation did not finish. Restoration will retry when a pending route write returns. Disconnect the local VPN or restart the phone, then verify your real location in Maps.")
            return
        }
        guard !isStoppingSimulation, cellularLaunchOperationID == nil else { return }
        if let expectedSession, simulationSessionID != expectedSession { return }

        cancelCellularHandoffWork(resetState: true)
        let sessionID = simulationSessionID
        isChangingSimulation = true
        isStoppingSimulation = true
        simulationSessionID = nil
        resendTask?.cancel()
        resendTask = nil

        if let sessionID {
            SimulationNotificationMonitor.shared.endSession(sessionID)
        }

        var didConfirmStop = false

        do {
            try await bridge.clearLocation()
            didConfirmStop = true
        } catch {
            invalidateConnectionReadiness()
            presentError(
                title: "Could Not Confirm Real Location",
                message: "Waypoint lost the simulation connection. Disconnect the local VPN or reboot if another app still reports the simulated point.\n\n\(error.localizedDescription)"
            )
        }

        simulatedCoordinate = nil
        BackgroundKeepAlive.shared.stop()
        UIApplication.shared.isIdleTimerDisabled = false
        if didConfirmStop {
            publishSimulationEvent(.stopped)
        }
        isStoppingSimulation = false
        isChangingSimulation = false
    }

    func beginResendLoop(for sessionID: UUID) {
        guard simulationSessionID == sessionID, simulatedCoordinate != nil, !stopCoordinator.isRunning else { return }
        guard !cellularHandoffState.pausesLocationWrites else { return }
        resendTask?.cancel()
        resendTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(4))
                guard !Task.isCancelled,
                      let self,
                      !self.cellularHandoffState.pausesLocationWrites,
                      self.simulationSessionID == sessionID,
                      !self.stopCoordinator.isRunning,
                      let coordinate = self.simulatedCoordinate else {
                    return
                }

                // A change of radio does not invalidate a retained session.
                // Keep writing on the same bridge, and report actual write failures.
                if case .succeeded = self.cellularHandoffState,
                   CellularPathMonitor.shared.activeConnection == .wifi {
                    self.cellularHandoffState = .idle
                }

                do {
                    try await self.bridge.setLocation(coordinate)
                    guard !Task.isCancelled, self.simulationSessionID == sessionID else { return }
                    SimulationNotificationMonitor.shared.recordHeartbeat(for: sessionID)
                } catch {
                    guard !Task.isCancelled, self.simulationSessionID == sessionID else { return }
                    self.simulationConnectionFailed(error, notificationSessionID: sessionID)
                    return
                }
            }
        }
    }

    func simulationConnectionFailed(
        _ error: Error,
        notificationSessionID: UUID,
        requireCurrentSession: Bool = true,
        duringCellularHandoff: Bool = false
    ) {
        if requireCurrentSession, simulationSessionID != notificationSessionID { return }
        guard !isStoppingSimulation, simulatedCoordinate != nil else { return }

        resendTask?.cancel()
        resendTask = nil
        cancelCellularHandoffWork(resetState: !duringCellularHandoff)
        simulationSessionID = nil
        simulatedCoordinate = nil
        BackgroundKeepAlive.shared.stop()
        UIApplication.shared.isIdleTimerDisabled = false
        SimulationNotificationMonitor.shared.reportUnexpectedStop(for: notificationSessionID)
        invalidateConnectionReadiness()
        if !duringCellularHandoff, cellularLaunchOperationID != nil {
            cellularLaunchState = .failed("The device connection closed before setup finished. Check your local VPN and retry.")
            publishSimulationEvent(.connectionLost)
            return
        }
        if !duringCellularHandoff { isSetupPresented = true }
        publishSimulationEvent(.connectionLost)
        if duringCellularHandoff {
            cellularHandoffState = .idle
            if cellularLaunchOperationID == nil {
                presentError(
                    title: "Cellular Handoff Failed",
                    message: "The retained developer session stopped responding during the handoff test, so the spoof may have stopped. A new session cannot be opened on cellular alone. Leave Wi-Fi off, reconnect the local VPN while cellular is on, enable Airplane Mode again, then prepare and restart the spoof.\n\n\(error.localizedDescription)"
                )
            } else if case .handoff = cellularLaunchState {
                cellularLaunchState = .failed(
                    "The spoof connection ended when mobile data returned. Turn Airplane Mode on and try again.\n\n\(error.localizedDescription)"
                )
            }
        } else {
            presentError(
                title: "Simulation Connection Ended",
                message: "The developer connection closed, so iOS may have returned to the real location.\n\n\(error.localizedDescription)"
            )
        }
    }
}

