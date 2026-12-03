import SwiftUI
import AVFoundation
import UIKit

struct EmergencyContactView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("emergency.contact.name") private var name = ""
    @AppStorage("emergency.contact.phone") private var phone = ""
    @State private var countdown: Int?
    @State private var countdownTask: Task<Void, Never>?
    @State private var player: AVAudioPlayer?
    @State private var callReady = false
    @State private var restoring = false
    @State private var alertID = UUID()
    @State private var ownsAudio = false
    @State private var audioStatus = ""
    @State private var restoreStatus = ""
    private var number: String {
        let digits = phone.filter { $0.isASCII && $0.isNumber }
        return phone.trimmingCharacters(in: .whitespaces).hasPrefix("+") ? "+" + digits : digits
    }
    var body: some View {
        NavigationStack {
            Form {
                Section("Emergency contact · saved on this iPhone") {
                    TextField("Contact name", text: $name)
                    TextField("Phone number including country code", text: $phone).keyboardType(.phonePad)
                }.disabled(countdown != nil || restoring)
                Section("Manual emergency action") {
                    Text("This app does not detect crashes. Use iPhone Emergency SOS for an emergency. The manual action below requests restoration of your real location, sounds a five-second alert, then offers a call to your contact. iOS requires confirmation to dial.")
                    Text("The alert uses the phone speaker and current volume; it is not guaranteed to be audible. GPS restoration can fail if the developer connection is lost. Your contact is not notified until you place a call.").font(.caption).foregroundStyle(.secondary)
                    Button("Restore real location & start alert", role: .destructive) { begin() }
                        .disabled(countdown != nil || restoring || model.isCellularLaunchRunning)
                    if let countdown {
                        Text("Alert · \(countdown) seconds").font(.title2.bold())
                        Button("I’m okay · cancel alert") { cancel(); callReady = false }
                        Text("Cancelling the alert does not restart spoofing.").font(.caption)
                    }
                    if restoring { ProgressView("Waiting for the location update to finish…"); Button("Cancel alert") { cancel(); callReady = false } }
                    if !audioStatus.isEmpty { Text(audioStatus).foregroundStyle(.orange) }
                    if !restoreStatus.isEmpty { Text(restoreStatus).foregroundStyle(.orange) }
                    if callReady {
                        if number.filter(\.isNumber).count >= 7 {
                            Button("Call \(name.isEmpty ? "emergency contact" : name)", systemImage: "phone.fill") {
                                guard let url = URL(string: "tel:\(number)") else { return }
                                UIApplication.shared.open(url)
                            }
                        } else { Text("Enter a valid contact number above to call.").foregroundStyle(.orange) }
                    }
                }
            }
            .navigationTitle("Emergency")
            .toolbar { Button("Done") { dismiss() } }
            .onDisappear { cancel() }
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
        cancel(); callReady = false; restoring = true; audioStatus = ""
        let operation = UUID(); alertID = operation
        restoreStatus = "Requesting real-location restoration…"
        NotificationCenter.default.post(name: Notification.Name("RoamEmergencyStop"), object: nil)
        Task { @MainActor in
            await model.stopSimulation()
            guard alertID == operation else { return }
            restoring = false
            restoreStatus = "Restoration was requested. Verify real GPS in Maps. If it remains spoofed, disconnect LocalDevVPN or restart the phone."
            startAlert()
        }
    }
    private func startAlert() {
        countdown = 5
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
            ownsAudio = true
            player = try AVAudioPlayer(data: EmergencyTone.wave())
            player?.volume = 1
            if player?.play() != true { audioStatus = "The alert could not play. Check the phone’s audio output and volume." }
        } catch { audioStatus = "Audio could not start; do not rely on an audible alert." }
        countdownTask = Task { @MainActor in
            do {
                for remaining in stride(from: 5, through: 1, by: -1) {
                    countdown = remaining
                    try await Task.sleep(for: .seconds(1))
                }
                cancel(); callReady = true
            } catch { }
        }
    }
}
