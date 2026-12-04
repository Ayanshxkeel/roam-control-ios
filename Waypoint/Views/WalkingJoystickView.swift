import SwiftUI

struct WalkingJoystickView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var accounts: AccountStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    let selected: SelectedCoordinate
    @AppStorage("joystick.walkingSpeed") private var speed = 3.0
    @AppStorage("pinAppearance") private var pin = "figure.walk"
    @AppStorage("preferredTravelMode") private var mode = "Walking"
    @State private var direction = CGSize.zero
    @State private var task: Task<Void, Never>?
    @State private var session: UUID?
    @State private var nudging = false
    @State private var safetyPresented = false
    @State private var approved = false
    @State private var status = "Ready · starts at your active spoof, otherwise the selected pin"
    @State private var pace = 0.0
    @State private var restore = false
    @State private var emergencyPresented = false
    private let radius = 65.0
    private var strength: Double { min(1, hypot(direction.width, direction.height)/radius) }
    var body: some View {
        NavigationStack {
            ScrollView {
            VStack(spacing: 12) {
                Text(status).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                let point = model.simulatedCoordinate ?? selected
                Text("\(point.latitude, specifier: "%.6f"), \(point.longitude, specifier: "%.6f")").font(.caption.monospaced())
                if task == nil {
                    Button("Start walking joystick", systemImage: "figure.walk") { approved = false; safetyPresented = true }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isChangingSimulation || model.isPreparing || model.isCellularLaunchRunning || model.areLocationWritesPausedForCellularHandoff)
                }
                ZStack {
                    Circle().fill(.ultraThinMaterial).overlay(Circle().stroke(.cyan.opacity(0.5)))
                    VStack { Text("N"); Spacer(); Text("S") }.padding(9)
                    HStack { Text("W"); Spacer(); Text("E") }.padding(9)
                    Circle().fill(.cyan.gradient).frame(width: 54, height: 54)
                        .shadow(color: .cyan.opacity(0.4), radius: 8)
                        .offset(direction)
                }
                .frame(width: 190, height: 190).contentShape(Circle())
                .highPriorityGesture(DragGesture(minimumDistance: 0).onChanged { value in
                    guard task != nil, session != nil, !nudging, phase == .active else { return }
                    let x = value.location.x - 95, y = value.location.y - 95
                    let distance = hypot(x,y), scale = distance > radius ? radius/distance : 1
                    direction = CGSize(width: x*scale, height: y*scale)
                }.onEnded { _ in hold() })
                .accessibilityLabel("Walking joystick. Use the half-metre step buttons for precise movement.")
                HStack {
                    ForEach([( "N", 0.0), ("E", 90.0), ("S", 180.0), ("W", 270.0)], id: \.0) { item in
                        Button("\(item.0) ½ m") { nudge(item.1) }.buttonStyle(.bordered)
                    }
                }.disabled(session == nil || task == nil || strength > 0.08 || nudging || model.isChangingSimulation)
                HStack { Text("Walking speed"); Spacer(); Text("\(pace, specifier: "%.1f") km/h").monospacedDigit() }
                Slider(value: $speed, in: 0.2...6, step: 0.1)
                Text("Maximum \(speed, specifier: "%.1f") km/h · push gently for slower movement. Release to hold position. Directions are geographic north/east, independent of map rotation.").font(.caption2).foregroundStyle(.secondary)
                Button("Stop & Restore", role: .destructive) {
                    restore = true; direction = .zero; task?.cancel()
                    if task == nil { Task { await model.stopSimulation(expectedSession: session); session = nil } }
                }.disabled(session == nil && task == nil)
                Text("Done holds the last spoofed location. Movement pauses when the app leaves the foreground. This does not follow roads automatically.").font(.caption2).foregroundStyle(.secondary)
            }
            .padding()
            }
            .navigationTitle("Walking joystick").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Emergency", role: .destructive) { hold(); emergencyPresented = true } }
                ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $safetyPresented, onDismiss: { if approved { start() } }) {
                SafetyDestinationView(kind: "walking") { approved = true }.environmentObject(accounts)
            }
            .sheet(isPresented: $emergencyPresented) { EmergencyContactView().environmentObject(model) }
            .onChange(of: phase) { _, phase in if phase != .active { hold() } }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("RoamEmergencyStop"))) { _ in restore = true; direction = .zero; task?.cancel() }
            .onDisappear { direction = .zero; task?.cancel() }
            .onAppear { speed = min(6, max(0.2, speed.isFinite ? speed : 3)) }
        }
        .presentationDetents([.height(620), .large])
        .presentationBackground(.regularMaterial)
        .presentationBackgroundInteraction(.enabled)
    }
    private func hold() {
        direction = .zero; pace = 0
        if let session, model.simulationSessionID == session { model.beginResendLoop(for: session) }
    }
    private func nudge(_ bearing: Double) {
        guard let session, !nudging, model.simulationSessionID == session, !model.isChangingSimulation else { return }
        nudging = true
        Task { @MainActor in
            defer { nudging = false }
            guard model.simulationSessionID == session, let point = model.simulatedCoordinate else { return }
            if await model.updateRoutePosition(WalkingMovement.step(from: point, metres: 0.5, bearing: bearing), session: session) {
                if let point = model.simulatedCoordinate { model.rememberSimulatedLocation(point) }
                model.beginResendLoop(for: session)
            } else { status = "Could not move. Check the device connection." }
        }
    }
    private func start() {
        guard task == nil, accounts.profile != nil else { return }
        approved = false; restore = false; direction = .zero
        let origin = model.simulatedCoordinate ?? selected
        task = Task { @MainActor in
            defer { task = nil; direction = .zero; pace = 0 }
            guard let owned = await model.startSimulationSession(at: origin),
                  model.simulationSessionID == owned else { status = "Could not start. Check pairing and VPN in Settings."; return }
            session = owned; pin = "figure.walk"; mode = "Walking"
            if Task.isCancelled { await model.stopSimulation(expectedSession: owned); session = nil; return }
            status = "Drag to walk · release to hold"
            var previousTick = ContinuousClock.now
            do {
                while !Task.isCancelled, model.simulationSessionID == owned {
                    let now = ContinuousClock.now, delta = (now - previousTick).components
                    previousTick = now
                    let seconds = min(0.25, max(0, Double(delta.seconds)+Double(delta.attoseconds)/1e18))
                    if strength > 0.08, !nudging, !model.isChangingSimulation, phase == .active, let point = model.simulatedCoordinate {
                        pace = speed * strength
                        let bearing = atan2(direction.width, -direction.height) * 180 / .pi
                        let next = WalkingMovement.step(from: point, metres: pace/3.6*seconds, bearing: bearing)
                        guard await model.updateRoutePosition(next, session: owned) else { status = "Device connection lost. Check Settings."; break }
                    } else { pace = 0 }
                    try await Task.sleep(for: .milliseconds(100))
                }
            } catch { }
            if restore {
                await model.stopSimulation(expectedSession: owned); session = nil; status = "Restoration requested · verify real GPS"
            } else if model.simulationSessionID == owned {
                if let point = model.simulatedCoordinate { model.rememberSimulatedLocation(point) }
                model.beginResendLoop(for: owned)
            } else { session = nil; status = "Session ended · check the device connection" }
        }
    }
}
