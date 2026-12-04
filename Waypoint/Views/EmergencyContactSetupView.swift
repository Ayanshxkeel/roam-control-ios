import SwiftUI

struct EmergencyContactSetupView: View {
    @EnvironmentObject private var contacts: EmergencyContactStore
    @EnvironmentObject private var accounts: AccountStore
    @State private var name = ""
    @State private var phone = ""
    @State private var error = ""
    var body: some View {
        GlassNavigationStack {
            GlassForm {
                Section("Set up your emergency contact") {
                    Text("Add a contact before using the spoofer. New and existing accounts complete this once per iPhone. You can change it later under Emergency.")
                    TextField("Contact name", text: $name).textContentType(.name)
                    TextField("Phone number with country code", text: $phone).keyboardType(.phonePad).textContentType(.telephoneNumber)
                    Text("Saved only on this iPhone for this account. It is not sent to the owner. Check the number with your contact; the app cannot verify that it is reachable.").font(.caption).foregroundStyle(.secondary)
                }
                Section {
                    Text("Manual SOS sounds a 10-second alert and offers a call requiring iOS confirmation. You can separately enable experimental impact alerts under Emergency. They may trigger on phone drops or miss crashes; they are not a reliable crash-detection service. Use Apple's Emergency SOS and supported Crash Detection for emergency protection.").font(.footnote)
                    Button("Save & continue") {
                        if !contacts.save(name: name, phone: phone) { error = "Enter a name and a valid phone number (7–15 digits, including country code)." }
                    }.disabled(EmergencyContact.make(name: name, phone: phone) == nil)
                    if !error.isEmpty { Text(error).foregroundStyle(.orange) }
                    Button("Sign out") { Task { await accounts.signOut() } }
                }
            }.navigationTitle("Emergency contact").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct SuspensionAccessView<Content: View>: View {
    let end: Date
    @ViewBuilder let content: () -> Content
    @EnvironmentObject private var accounts: AccountStore
    @State private var completedDeadline = Date.distantPast
    var body: some View {
        Group {
            if end <= Date() || completedDeadline >= end { content() }
            else {
                VStack(spacing: 14) {
                    Image(systemName: "clock.badge.exclamationmark").font(.largeTitle)
                    Text("Account temporarily suspended").font(.title2.bold())
                    Text("Spoofing becomes available when this countdown ends.")
                    Text(timerInterval: Date()...end, countsDown: true).font(.largeTitle.monospacedDigit())
                    Button("Sign out") { Task { await accounts.signOut() } }
                }.padding(20).modifier(ClearGlassPanel(cornerRadius: 28)).padding()
            }
        }.task(id: end) {
            do {
                try await Task.sleep(for: .seconds(max(0, end.timeIntervalSinceNow)))
                completedDeadline = end
            } catch { }
        }
    }
}
