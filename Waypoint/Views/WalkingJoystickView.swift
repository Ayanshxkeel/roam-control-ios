import SwiftUI

struct WalkingJoystickView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var accounts: AccountStore
    @Environment(\.scenePhase) private var phase
    let selected: SelectedCoordinate
    let close: () -> Void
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
    @State private var lastUpdate: Date?
    private let radius = 38.0
    private var strength: Double { min(1, hypot(direction.width, direction.height)/radius) }
    var body: some View {
        VStack(spacing: 7) {
            panelHeader
            HStack(spacing: 8) { joystick; actionButtons.frame(width: 92) }
            speedControl
            coordinateReadout
            Text(status).font(.caption2).foregroundStyle(.secondary).lineLimit(2)
        }
        .padding(12).frame(width: 244)
        .modifier(ClearGlassPanel(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(.white.opacity(0.25)))
        .sheet(isPresented: $safetyPresented, onDismiss: { if approved { start() } }) {
            SafetyDestinationView(kind: "walking") { approved = true }.environmentObject(accounts)
        }
        .onChange(of: phase) { _, phase in if phase != .active { hold() } }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("RoamEmergencyStop"))) { _ in restore = true; direction = .zero; task?.cancel() }
        .onDisappear { direction = .zero; task?.cancel() }
        .onAppear { speed = min(6, max(0.2, speed.isFinite ? speed : 3)) }
    }
    private var panelHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "figure.walk").foregroundStyle(.cyan)
            Text("Walk").font(.subheadline.bold())
            Spacer()
            Text(String(format: "%.1f km/h", pace)).font(.caption).monospacedDigit()
            Button { close() } label: { Image(systemName: "xmark").frame(width: 32, height: 32) }.accessibilityLabel("Close joystick and hold location")
        }
    }
    private var joystick: some View {
        ZStack {
            Circle().fill(.ultraThinMaterial).overlay(Circle().stroke(.white.opacity(0.35)))
            VStack { Text("N"); Spacer(); Text("S") }.padding(6)
            HStack { Text("W"); Spacer(); Text("E") }.padding(6)
            Circle().fill(.cyan.gradient).frame(width: 38, height: 38).shadow(color: .cyan.opacity(0.3), radius: 4).offset(direction)
        }
        .font(.system(size: 9, weight: .medium))
        .frame(width: 120, height: 120).contentShape(Circle())
        .highPriorityGesture(DragGesture(minimumDistance: 0).onChanged { value in
            guard task != nil, session != nil, !nudging, phase == .active else { return }
            let x = value.location.x - 60, y = value.location.y - 60
            let distance = hypot(x,y), scale = distance > radius ? radius/distance : 1
            direction = CGSize(width: x*scale, height: y*scale)
        }.onEnded { _ in hold() })
        .accessibilityLabel("Walking joystick. Release to hold position.")
    }
    private var actionButtons: some View {
        VStack(spacing: 7) {
            if task == nil {
                Button("Start", systemImage: "play.fill") { approved = false; safetyPresented = true }
                    .buttonStyle(.borderedProminent)
                    .disabled(model.isChangingSimulation || model.isPreparing || model.isCellularLaunchRunning || model.areLocationWritesPausedForCellularHandoff)
            } else {
                Button("Hold", systemImage: "pause.fill") { hold() }.buttonStyle(.bordered)
            }
            HStack(spacing: 4) { stepButton("N", 0); stepButton("E", 90) }
            HStack(spacing: 4) { stepButton("S", 180); stepButton("W", 270) }
            Button("Restore", role: .destructive) {
                restore = true; direction = .zero; task?.cancel()
                if task == nil { Task { await model.stopSimulation(expectedSession: session); session = nil } }
            }.disabled(session == nil && task == nil)
        }.font(.caption).controlSize(.mini)
    }
    private var speedControl: some View {
        HStack(spacing: 6) {
            Slider(value: $speed, in: 0.2...6, step: 0.1).tint(.cyan).accessibilityLabel("Maximum walking speed")
            Text(String(format: "%.1f max", speed)).font(.caption2).monospacedDigit()
        }
    }
    private var coordinateReadout: some View {
        let point = model.simulatedCoordinate ?? selected
        let active = session != nil && model.simulationSessionID == session && lastUpdate != nil
        return HStack(spacing: 5) {
            Circle().fill(active ? Color.green : Color.gray).frame(width: 5, height: 5)
            Text(String(format: "%.6f, %.6f", point.latitude, point.longitude)).font(.system(size: 10, design: .monospaced))
        }
    }
    private func stepButton(_ title: String, _ bearing: Double) -> some View {
        Button("\(title) ½m") { nudge(bearing) }
            .buttonStyle(.bordered).frame(minWidth: 40, minHeight: 32).contentShape(Rectangle())
            .disabled(session == nil || task == nil || strength > 0.08 || nudging || model.isChangingSimulation)
    }
    private func hold() {
        direction = .zero; pace = 0
        if session != nil { status = "Position held · close keeps this location" }
        if let session, model.simulationSessionID == session { model.beginResendLoop(for: session) }
    }
    private func nudge(_ bearing: Double) {
        guard let session, !nudging, model.simulationSessionID == session, !model.isChangingSimulation else { return }
        nudging = true
        Task { @MainActor in
            defer { nudging = false }
            guard model.simulationSessionID == session, let point = model.simulatedCoordinate else { return }
            if await model.updateRoutePosition(WalkingMovement.step(from: point, metres: 0.5, bearing: bearing), session: session) {
                lastUpdate = Date(); status = "Moved ½ metre"
                if let point = model.simulatedCoordinate { model.rememberSimulatedLocation(point) }
                model.beginResendLoop(for: session)
            } else { status = "Could not move. Check the device connection." }
        }
    }
    private func start() {
        guard task == nil, accounts.profile != nil else { return }
        approved = false; restore = false; direction = .zero; lastUpdate = nil
        let origin = model.simulatedCoordinate ?? selected
        task = Task { @MainActor in
            defer { task = nil; direction = .zero; pace = 0 }
            let activated: UUID?
            if let active = model.simulationSessionID, model.simulatedCoordinate != nil,
               !model.areLocationWritesPausedForCellularHandoff { activated = active }
            else { activated = await model.startSimulationSession(at: origin) }
            guard let owned = activated, model.simulationSessionID == owned else { status = "Could not start. Check pairing and VPN in Settings."; return }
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
                        let sample = WalkingMovement.sample(from: point, x: direction.width, y: direction.height, radius: radius, speed: speed, elapsed: seconds)
                        pace = sample.pace
                        guard await model.updateRoutePosition(sample.coordinate, session: owned) else { status = "Device update failed · check Settings"; break }
                        lastUpdate = Date(); status = "Live updates · release to hold"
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
