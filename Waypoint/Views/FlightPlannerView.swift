import SwiftUI
import MapKit

struct FlightPlannerView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var accounts: AccountStore
    @Environment(\.dismiss) private var dismiss
    let origin: SelectedCoordinate?
    let destination: SelectedCoordinate
    let showRoute: (MKPolyline?) -> Void
    @AppStorage("pinAppearance") private var pinAppearance = "mappin.circle.fill"
    @AppStorage("preferredTravelMode") private var preferredTravelMode = "Driving"
    @State private var from = ""
    @State private var to = ""
    @State private var minutes = 60.0
    @State private var path: FlightPath?
    @State private var error = ""
    @State private var safetyPresented = false
    @State private var approved = false
    @State private var task: Task<Void, Never>?
    @State private var paused = false
    @State private var progress = 0.0
    @State private var loading = false
    @State private var initialized = false
    @State private var previewID = UUID()
    @State private var previewTask: Task<Void, Never>?
    @State private var status = ""
    @State private var emergencyPresented = false
    var body: some View {
        GlassNavigationStack {
            GlassForm {
                Section("Simulated flight") {
                    Text("Great-circle simulation between two places. This does not use airline schedules, airways, live flight positions or aircraft altitude.").font(.caption).foregroundStyle(.secondary)
                    TextField("Origin airport, place or latitude, longitude", text: $from)
                    TextField("Destination airport, place or latitude, longitude", text: $to)
                    Stepper("Flight duration: \(Int(minutes)) minutes", value: $minutes, in: 1...1440, step: 5)
                    Button(loading ? "Finding places…" : "Preview flight") { preview() }.disabled(loading || from.isEmpty || to.isEmpty)
                }.disabled(task != nil)
                if !error.isEmpty { Text(error).foregroundStyle(.orange) }
                if path != nil {
                    Section {
                        ProgressView(value: progress)
                        if !status.isEmpty { Text(status) }
                        if task == nil {
                            Button("Start flight simulation") { approved = false; safetyPresented = true }
                                .disabled(model.isChangingSimulation || model.isCellularLaunchRunning)
                        } else {
                            Button(paused ? "Resume" : "Pause") { paused.toggle() }
                            Button("Stop & Restore", role: .destructive) { stop() }
                        }
                        if task == nil, model.simulatedCoordinate != nil {
                            Button("Stop & Restore held location", role: .destructive) { Task { await model.stopSimulation() } }
                                .disabled(model.isChangingSimulation)
                        }
                        Text("Keep this screen open during playback. Closing it stops updates and requests restoration.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Flight simulation")
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Emergency", role: .destructive) { emergencyPresented = true } }; ToolbarItem(placement: .topBarTrailing) { Button("Done") { dismiss() } } }
            .sheet(isPresented: $model.isCellularStartPresented) {
                CellularStartView().environmentObject(model)
            }
            .sheet(isPresented: $emergencyPresented) { EmergencyContactView().environmentObject(model) }
            .onAppear {
                guard !initialized else { return }
                initialized = true
                if let origin { from = "\(origin.latitude), \(origin.longitude)" }
                to = "\(destination.latitude), \(destination.longitude)"
            }
            .onChange(of: from) { _, _ in invalidate() }
            .onChange(of: to) { _, _ in invalidate() }
            .sheet(isPresented: $safetyPresented, onDismiss: { if approved { start() } }) {
                SafetyDestinationView(kind: "flight") { approved = true }.environmentObject(accounts)
            }
            .onReceive(NotificationCenter.default.publisher(for: Notification.Name("RoamEmergencyStop"))) { _ in stop() }
            .onDisappear { previewID = UUID(); previewTask?.cancel(); stop(); showRoute(nil) }
        }
    }
    private func invalidate() { guard task == nil else { return }; previewID = UUID(); previewTask?.cancel(); loading = false; path = nil; error = ""; showRoute(nil) }
    private func find(_ text: String) async throws -> CLLocationCoordinate2D {
        let parts = text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        if parts.count == 2, let lat = Double(parts[0]), let lon = Double(parts[1]) {
            let p = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            if CLLocationCoordinate2DIsValid(p) { return p }
        }
        let request = MKLocalSearch.Request(); request.naturalLanguageQuery = text
        guard let first = try await MKLocalSearch(request: request).start().mapItems.first else { throw URLError(.resourceUnavailable) }
        return first.placemark.coordinate
    }
    private func preview() {
        guard task == nil else { return }
        loading = true; error = ""; path = nil; showRoute(nil)
        let source = from, target = to
        let operation = UUID(); previewID = operation
        previewTask?.cancel()
        previewTask = Task { @MainActor in
            defer { if previewID == operation { loading = false } }
            do {
                async let a = find(source); async let b = find(target)
                let result = try await FlightPath(origin: a, destination: b)
                guard !Task.isCancelled, previewID == operation, source == from, target == to else { return }
                path = result; progress = 0
                let points = (0...180).map { result.position(fraction: Double($0)/180) }
                showRoute(MKGeodesicPolyline(coordinates: points, count: points.count))
                status = "Preview ready · check the selected endpoints on the map"
            } catch { if !Task.isCancelled, previewID == operation { self.error = error.localizedDescription } }
        }
    }
    private func start() {
        guard let path, task == nil, !loading, accounts.profile != nil else { return }
        approved = false; paused = false; progress = 0
        preferredTravelMode = "Flight"; pinAppearance = "airplane"
        let duration = minutes * 60
        task = Task { @MainActor in
            var owned: UUID?
            defer { task = nil }
            guard let session = await model.startSimulationSession(at: SelectedCoordinate(path.origin)),
                  model.simulationSessionID == session else { status = "Could not start. Check device setup."; return }
            owned = session
            if Task.isCancelled { await model.stopSimulation(expectedSession: session); return }
            var elapsed = 0.0, previous = ContinuousClock.now
            do {
                while !Task.isCancelled, model.simulationSessionID == session {
                    let now = ContinuousClock.now, delta = (now - previous).components
                    previous = now
                    if !paused { elapsed += Double(delta.seconds) + Double(delta.attoseconds)/1e18 }
                    progress = min(1, elapsed/duration)
                    let point = SelectedCoordinate(path.position(fraction: progress))
                    guard await model.updateRoutePosition(point, session: session) else { status = "Device update failed."; break }
                    status = paused ? "Paused · holding position" : "Flying · \(Int(progress * 100))%"
                    if progress >= 1 {
                        model.rememberSimulatedLocation(point); model.beginResendLoop(for: session)
                        status = "Arrived · holding destination"; return
                    }
                    try await Task.sleep(for: .milliseconds(100))
                }
            } catch { status = "Flight stopped" }
            if let owned { await model.stopSimulation(expectedSession: owned) }
        }
    }
    private func stop() {
        guard task != nil else { return }
        task?.cancel()
    }
}
