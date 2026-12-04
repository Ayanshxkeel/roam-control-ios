import Combine
import CoreMotion
import SwiftUI
import UIKit

@MainActor final class ImpactAlertController: ObservableObject {
    @Published private(set) var status = "Impact alerts are off"
    private let motion = CMMotionManager()
    private var rule = ImpactSpikeRule()
    private var generation = UUID()
    private var monitoringAccount: UUID?
    private var window: UIWindow?
    private weak var previousKeyWindow: UIWindow?
    var hasAlert: Bool { window != nil }

    func update(enabled: Bool, model: AppModel, contacts: EmergencyContactStore, accounts: AccountStore) {
        guard enabled, let account = contacts.accountID, accounts.profile?.id == account, contacts.isReady(for: account),
              model.simulatedCoordinate != nil, UIApplication.shared.applicationState == .active,
              !hasAlert else {
            stopMonitoring()
            if !hasAlert { status = contacts.impactAlertsEnabled ? "Paused · requires an active spoof and foreground app" : "Impact alerts are off" }
            return
        }
        if motion.isAccelerometerActive, monitoringAccount == account { return }
        stopMonitoring()
        guard motion.isAccelerometerAvailable else { status = "This device has no available accelerometer"; return }
        let operation = UUID(); generation = operation; monitoringAccount = account
        rule.resetSampling()
        status = "Experimental impact monitoring · foreground only"
        motion.accelerometerUpdateInterval = 0.02
        motion.startAccelerometerUpdates(to: .main) { [weak self, weak model, weak contacts, weak accounts] data, error in
            guard let data else {
                if error != nil { Task { @MainActor [weak self] in
                    guard let self, self.generation == operation else { return }
                    self.stopMonitoring(); self.status = "Motion data is unavailable. Do not rely on impact alerts."
                } }
                return
            }
            let x = data.acceleration.x, y = data.acceleration.y, z = data.acceleration.z, timestamp = data.timestamp
            Task { @MainActor [weak self, weak model, weak contacts, weak accounts] in
                guard let self, let model, let contacts, let accounts, self.generation == operation,
                      accounts.profile?.id == account, !accounts.isSuspended,
                      contacts.accountID == account, contacts.impactAlertsEnabled,
                      contacts.isReady(for: account), model.simulatedCoordinate != nil,
                      UIApplication.shared.applicationState == .active else { return }
                if self.rule.sample(x: x, y: y, z: z, time: timestamp) != nil {
                    self.stopMonitoring()
                    self.status = "Possible impact · restoration and warning requested"
                    // Stop requests do not depend on successfully presenting the alert window.
                    NotificationCenter.default.post(name: Notification.Name("RoamEmergencyStop"), object: nil)
                    model.closeCellularLaunch()
                    Task { await model.stopSimulation() }
                    self.present(model: model, contacts: contacts, accounts: accounts)
                }
            }
        }
    }
    func stopMonitoring() {
        generation = UUID(); monitoringAccount = nil
        motion.stopAccelerometerUpdates()
    }
    func cancel() {
        stopMonitoring()
        window?.isHidden = true; window?.rootViewController = nil; window = nil
        previousKeyWindow?.makeKey(); previousKeyWindow = nil
        status = "Impact monitoring pauses when not spoofing in the foreground"
    }
    private func present(model: AppModel, contacts: EmergencyContactStore, accounts: AccountStore) {
        guard window == nil,
              let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }) else {
            status = "Could not show the impact alert. Restoration was requested; use iPhone Emergency SOS if needed."
            return
        }
        previousKeyWindow = scene.windows.first(where: \.isKeyWindow)
        let alertWindow = UIWindow(windowScene: scene)
        alertWindow.windowLevel = UIWindow.Level(rawValue: UIWindow.Level.alert.rawValue + 1)
        alertWindow.rootViewController = UIHostingController(rootView:
            EmergencyContactView(automaticImpact: true, onClose: { [weak self] in self?.cancel() })
                .environmentObject(model).environmentObject(contacts).environmentObject(accounts)
                .environmentObject(self).environment(\.scenePhase, .active)
        )
        window = alertWindow
        alertWindow.makeKeyAndVisible()
    }
}
