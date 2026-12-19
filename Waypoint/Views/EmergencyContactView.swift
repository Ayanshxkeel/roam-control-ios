import SwiftUI
import AVFoundation
import UIKit

struct EmergencyContactView: View {
    @EnvironmentObject private var model: AppModel
    var automaticImpact = false
    var onClose: (() -> Void)? = nil
    @EnvironmentObject private var impactAlerts: ImpactAlertController
    @EnvironmentObject private var accounts: AccountStore
    @EnvironmentObject private var contacts: EmergencyContactStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var automaticStarted = false
    @State private var alertAccount: UUID?
    @State private var name = ""
    @State private var phone = ""
    @State private var countdown: Int?
    @State private var countdownTask: Task<Void, Never>?
    @State private var player: AVAudioPlayer?
    @State private var callContact: EmergencyContact?
    @State private var callReady = false
    @State private var restoring = false
    @State private var alertID = UUID()
    @State private var ownsAudio = false
    @State private var audioStatus = ""
    @State private var restoreStatus = ""
    @State private var contactStatus = ""
    var body: some View {
        GlassNavigationStack {
            GlassForm {
                Section("Emergency contact · saved on this iPhone") {
                    TextField("Contact name", text: $name).textContentType(.name)
                    TextField("Phone number including country code", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                    Button("Save contact") {
                        contactStatus = contacts.save(name: name, phone: phone) ? "Contact saved for this account." : "Enter a name and a valid phone number (7–15 digits)."
                    }.disabled(EmergencyContact.make(name: name, phone: phone) == nil)
                    if !contactStatus.isEmpty { Text(contactStatus).font(.caption) }
                    Text("Saved for this account only; never sent to the owner. Changes take effect after Save contact.").font(.caption).foregroundStyle(.secondary)
                }.disabled(countdown != nil || restoring)
                if !automaticImpact {
                    Section("Experimental impact alert") {
                        Toggle("Enable possible-impact alerts", isOn: $contacts.impactAlertsEnabled)
                        Text("While this app is open and spoofing, an abrupt high accelerometer spike can request real-GPS restoration and start a 10-second beep warning. If you do not cancel, the iPhone call-confirmation prompt opens for your saved contact. You must confirm to dial.").font(.footnote)
                        Text("This is not validated crash detection. Dropping or shaking the phone can trigger it, and genuine crashes may be missed. It does not monitor while locked, closed or in the background. Sound depends on audio output and volume. Sensor data stays on this phone. Do not rely on it for emergency protection.").font(.caption).foregroundStyle(.secondary)
                        Text(impactAlerts.status).font(.caption).foregroundStyle(.secondary)
                    }
                }
                Section(automaticImpact ? "Possible impact · not a confirmed crash" : "Manual SOS · not crash detection") {
                    Text(automaticImpact ? "A strong phone impact was detected. Real-location restoration was requested. Tap I’m okay within 10 seconds to cancel the warning. Otherwise the saved contact’s call-confirmation prompt will open; a call still requires your confirmation." : "Start SOS to request real-location restoration and immediately sound a 10-second alert. Tap I’m okay to cancel. After the countdown, tap Call contact and confirm the iPhone call prompt.")
                    Text("This app cannot reliably identify a crash or silently place a call. The sound depends on your volume and audio output. GPS restoration may fail if the developer connection is lost. Use iPhone Emergency SOS in an emergency.").font(.caption).foregroundStyle(.secondary)
                    Button("Restore real location & start alert", role: .destructive) { begin() }
                        .disabled(countdown != nil || restoring || contacts.contact == nil)
                    if let countdown {
                        Text("Alert · \(countdown) seconds").font(.title2.bold()).monospacedDigit()
                        Button("I’m okay · cancel alert") { cancel(); callReady = false; onClose?() }
                            .buttonStyle(.borderedProminent)
                        Text("Cancelling the alert does not restart spoofing.").font(.caption)
                    }
                    if restoring { ProgressView("Requesting real-location restoration…") }
                    if !audioStatus.isEmpty { Text(audioStatus).foregroundStyle(.orange) }
                    if !restoreStatus.isEmpty { Text(restoreStatus).foregroundStyle(.orange) }
                    if callReady, let contact = callContact {
                        Button("Call \(contact.name)", systemImage: "phone.fill") {
                            openCallPrompt(contact)
                        }
                        Text("Calls are placed only after you confirm the iPhone call prompt.").font(.caption)
                    }
                }
            }
            .navigationTitle("Emergency").navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Done") { if let onClose { onClose() } else { dismiss() } }.disabled(countdown != nil) }
            .onAppear {
                name = contacts.contact?.name ?? ""; phone = contacts.contact?.phone ?? ""
                if automaticImpact, !automaticStarted { automaticStarted = true; begin() }
            }
            .onChange(of: contacts.accountID) { _, id in
                if id != alertAccount { cancel(); callReady = false; onClose?() }
            }
            .onDisappear { cancel() }
            .onChange(of: phase) { _, next in
                if next != .active, countdown != nil {
                    cancel(); callReady = true
                    audioStatus = "Alert interrupted when the app left the foreground. No call was made."
                }
            }
        }.interactiveDismissDisabled(countdown != nil)
    }
    private func openCallPrompt(_ contact: EmergencyContact) {
        guard UIApplication.shared.applicationState == .active,
              contacts.accountID == alertAccount, accounts.profile?.id == alertAccount, contacts.contact == contact,
              let url = URL(string: "tel:\(contact.phone)") else {
            audioStatus = "The call prompt could not open. Use the Phone app to call your contact."
            return
        }
        audioStatus = "Confirm or cancel the iPhone call prompt. Opening it does not confirm a call."
        UIApplication.shared.open(url) { opened in
            if !opened { audioStatus = "The call prompt could not open. Use the Phone app to call your contact." }
        }
    }
    private func cancel() {
        alertID = UUID(); restoring = false
        countdownTask?.cancel(); countdownTask = nil; countdown = nil
        player?.stop(); player = nil
        if ownsAudio {
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            ownsAudio = false
        }
    }
    private func begin() {
        guard let contact = contacts.contact, contact.isValid, contacts.accountID == accounts.profile?.id else { return }
        cancel(); callReady = false; restoring = true; audioStatus = ""; callContact = contact; alertAccount = contacts.accountID
        let operation = UUID(); alertID = operation
        restoreStatus = "Requesting real-location restoration…"
        NotificationCenter.default.post(name: Notification.Name("RoamEmergencyStop"), object: nil)
        model.closeCellularLaunch()
        // Audio/countdown must not wait for a potentially stalled developer connection.
        startAlert()
        Task { @MainActor in
            await model.stopSimulation()
            guard alertID == operation else { return }
            restoring = false
            restoreStatus = "Restoration was requested. Verify real GPS in Maps. If it remains spoofed, disconnect the local VPN or restart the phone."
        }
    }
    private func startAlert() {
        countdown = EmergencyTone.duration
        let clock = EmergencyCountdown(now: ProcessInfo.processInfo.systemUptime)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            ownsAudio = true
            player = try AVAudioPlayer(data: EmergencyTone.wave())
            player?.volume = 1
            if player?.play() != true { audioStatus = "The alert could not play. Check audio output and volume." }
        } catch { audioStatus = "Audio could not start; do not rely on an audible alert." }
        countdownTask = Task { @MainActor in
            do {
                while true {
                    try Task.checkCancellation()
                    let remaining = clock.remaining(at: ProcessInfo.processInfo.systemUptime)
                    guard remaining > 0 else { break }
                    countdown = remaining
                    try await Task.sleep(for: .milliseconds(100))
                }
                cancel(); callReady = true
                if automaticImpact, contacts.impactAlertsEnabled,
                   contacts.accountID == alertAccount, let contact = callContact {
                    openCallPrompt(contact)
                }
            } catch { }
        }
    }
}
