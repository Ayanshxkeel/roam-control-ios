import MapKit
import SwiftUI
import UserNotifications

extension RoutePlannerView {
    var body: some View {
        VStack(spacing: 0) {
            Button {
                if deviceTask != nil || route != nil { withAnimation { collapsed.toggle() } } else { close() }
            } label: {
                HStack(spacing: 8) {
                    Capsule().fill(.secondary.opacity(0.5)).frame(width: 36, height: 4)
                    Image(systemName: collapsed ? "chevron.up" : "chevron.down").font(.caption2)
                }.frame(maxWidth: .infinity).frame(height: 28)
                    .accessibilityLabel(collapsed ? "Expand route panel" : "Collapse route panel")
            }
            .buttonStyle(.plain)
            HStack {
                Label(collapsed ? "Trip" : "Route planner", systemImage: "point.topleft.down.to.point.bottomright.curvepath")
                    .font(.headline).foregroundStyle(RoamStyle.aqua)
                Spacer()
                Button("Emergency", systemImage: "sos.circle", role: .destructive) { emergencyPresented = true }.font(.caption)
            }.padding(.horizontal, 18)
            if collapsed { compactStats }
            GlassForm {
            if deviceTask == nil, let saved = interrupted {
                Section("Interrupted route") {
                    Button("Prepare to resume") { loadSaved(saved, resume: true) }
                    if let point = saved.lastPoint {
                        Button("Hold last position") {
                            pendingSafetyAction = .hold(point); safetyApproved = false; safetyPresented = true
                        }
                    }
                    Button("Restore real location", role: .destructive) {
                        Task {
                            await model.stopSimulation()
                            if model.isReady { interruptedData = Data() }
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            Section("Route") {
                TextField("Origin", text: $origin).shadow(color: .black.opacity(0.9), radius: 1, y: 1)
                    .focused($field, equals: .origin)
                    .disabled(locationOrigin || usesFixedOrigin)
                Button {
                    if usesFixedOrigin {
                        usesFixedOrigin = false
                        locationOrigin = false
                        origin = ""
                        startingPin = nil
                        field = .origin
                        return
                    }
                    locationOrigin.toggle()
                    origin = locationOrigin ? "Current location" : ""
                    startingPin = nil
                    field = nil
                } label: {
                    Label((locationOrigin || usesFixedOrigin) ? "Enter a different origin" : "Use current location", systemImage: "location")
                }
                TextField("Destination", text: $destination).shadow(color: .black.opacity(0.9), radius: 1, y: 1)
                    .focused($field, equals: .destination)
                if let endpoint = field {
                    ForEach(search.suggestions) { result in
                        Button {
                            let label = [result.title, result.subtitle].filter { !$0.isEmpty }.joined(separator: ", ")
                            if endpoint == .origin { origin = label; startingPin = nil }
                            else { destination = label }
                            field = nil
                        } label: {
                            VStack(alignment: .leading) {
                                PlannerText(result.title)
                                PlannerText(result.subtitle).font(.caption)
                            }
                        }
                    }
                }
                Button(openingTransit ? "Opening transit…" : "Real transit schedules in Apple Maps", systemImage: "tram.fill") { openTransit() }
                    .disabled(openingTransit || deviceTask != nil || origin.isEmpty || destination.isEmpty)
                PlannerText("For a fictional route inside Roam Control, choose Bus simulation below. The separate Real transit button opens Apple Maps; generated bus stops are not real services or timetables.").font(.caption)
                Picker("Travel mode", selection: $mode) {
                    ForEach(TravelMode.allCases) { PlannerText($0.title).tag($0) }
                }.disabled(deviceTask != nil)
                .onChange(of: mode) { _, selected in
                    preferredTravelMode = selected.rawValue
                    if let symbol = TravelPin.symbol(for: selected.rawValue) { pinAppearance = symbol }
                }
                .onChange(of: preferredTravelMode) { _, selected in
                    if deviceTask == nil, let next = TravelMode(rawValue: selected) { mode = next }
                }
                if mode == .driving {
                    Toggle("Prefer streets · avoid highways", isOn: $avoidHighways).disabled(deviceTask != nil)
                    Toggle("Avoid toll roads", isOn: $avoidTolls).disabled(deviceTask != nil)
                    PlannerText("Preferences are sent to Apple Maps. Available alternatives depend on the area; avoiding a road is not guaranteed.").font(.caption)
                }
                Button(isLoading ? "Loading route…" : "Preview route") {
                    field = nil
                    let request = key
                    isLoading = true
                    Task { await preview(request) }
                }
                .disabled(isLoading || key.origin.isEmpty || key.destination.isEmpty)
                if let errorMessage {
                    PlannerText(errorMessage)
                }
            }
            .disabled(deviceTask != nil)
            .listRowBackground(Color.clear)
            if mode == .bus, let route, let bus = BusSimulationSchedule(distance: route.distance) {
                Section("Simulated bus · not real transit") {
                    PlannerText("Road-based simulation at 28 km/h with generated stops and 20-second waits. No real bus lines, timetables or transfer information.").font(.caption)
                    ForEach(bus.stops) { stop in
                        LabeledContent(stop.id == 0 ? "Boarding · 15-second wait" : "Simulated stop \(stop.id) · 20-second wait", value: "\(Int(stop.fraction * 100))% of route")
                    }
                }.listRowBackground(Color.clear)
            }
            Section("Schedule") {
                DatePicker("Departure", selection: $departure).disabled(deviceTask != nil)
                if mode == .driving {
                    LabeledContent("Speed", value: "+\(Int(speedOffset)) km/h")
                    Slider(value: $speedOffset, in: 0...50, step: 1) { PlannerText("Speed above posted limit") }
                        .disabled(deviceTask != nil)
                    PlannerText("Offset above the posted limit. Missing limits use 40 km/h.")
                        .font(.caption)
                } else if mode != .bus {
                    Toggle("Custom speed", isOn: $customPace).disabled(deviceTask != nil)
                }
                if customPace && mode != .driving && mode != .bus {
                    LabeledContent("Cruising target", value: "\(Int(speed)) km/h")
                        .monospacedDigit()
                    Slider(value: $speed, in: 1...250, step: 1) {
                        PlannerText("Cruising target")
                    }
                    .disabled(deviceTask != nil)
                }
                Toggle("Timed stop on route", isOn: $stopEnabled)
                    .disabled(deviceTask != nil)
                if stopEnabled {
                    LabeledContent("Stop at", value: "\(Int(stopFraction * 100))% of planned time")
                    Slider(value: $stopFraction, in: 0.1...0.9, step: 0.05)
                        .accessibilityLabel("Stop position")
                        .disabled(deviceTask != nil)
                    Stepper("Wait \(stopMinutes) min", value: $stopMinutes, in: 1...60)
                        .disabled(deviceTask != nil)
                }
                if let route {
                    let estimate = confirmedStart == nil ? estimatedDuration(for: route) : confirmedDuration
                    LabeledContent(mode == .bus ? "Base road travel estimate" : "Suggested travel time", value: Duration.seconds(route.expectedTravelTime).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                    LabeledContent("Estimated arrival", value: TripTiming.arrival(plannedDeparture: departure, confirmedStart: confirmedStart, duration: estimate, arrivedAt: arrivedAt).formatted(date: .abbreviated, time: .shortened))
                }
            }
            .listRowBackground(Color.clear)
            Section {
                if let waitingUntil {
                    TimelineView(.periodic(from: .now, by: 1)) { clock in
                        if clock.date < waitingUntil {
                            PlannerText("Departs in") + PlannerText(" ") + PlannerText(waitingUntil, style: .timer)
                        }
                    }
                }
                if !paceReason.isEmpty, confirmedStart != nil { PlannerText(paceReason).font(.caption) }
                if let drivingRoad, mode == .driving, route != nil {
                    LabeledContent("Known speed limits", value: drivingRoad.knownLimitCoverage.formatted(.percent.precision(.fractionLength(0))))
                }
                if let lastAccepted {
                    LabeledContent("Last location update", value: lastAccepted.formatted(date: .omitted, time: .standard))
                }
                if deviceTask == nil, route != nil, deviceStatus == "Device updates stopped. Check the connection." {
                    Button("Retry from last confirmed point") {
                        if let saved = interrupted { loadSaved(saved, resume: true) }
                    }
                }
                if let deviceStatus {
                    Label(deviceStatus, systemImage: "location.circle").font(.headline).modifier(CyanTextGlow())
                }
                if variants.count > 1, deviceTask == nil, !arrived {
                    Picker("Route alternative", selection: $variantIndex) {
                        ForEach(variants.indices, id: \.self) { index in
                            let option = variants[index]
                            PlannerText("\(option.name.isEmpty ? "Route \(index + 1)" : option.name) · \(option.distance / 1000, specifier: "%.1f") km · \(Int((mode == .bus ? estimatedDuration(for: option) : option.expectedTravelTime) / 60)) min").tag(index)
                        }
                    }
                    .disabled(isLoading)
                    .onChange(of: variantIndex) { _, index in
                        guard variants.indices.contains(index) else { return }
                        let option = variants[index]
                        let requestKey = key
                        let operation = UUID(); variantID = operation
                        route = nil
                        isLoading = true
                        Task {
                            let road = mode == .driving ? await DrivingRoad.load(option.polyline) : nil
                            guard variantID == operation, requestKey == key else { return }
                            isLoading = false
                            guard variantIndex == index, variants.indices.contains(index), variants[index] === option else { return }
                            drivingRoad = road
                            route = option
                            showRoute(option.polyline)
                        }
                    }
                }
                if let route {
                    let duration = confirmedStart == nil
                        ? estimatedDuration(for: route)
                        : confirmedDuration
                    let arrival = TripTiming.arrival(plannedDeparture: departure, confirmedStart: confirmedStart, duration: duration, arrivedAt: arrivedAt)
                    ProgressView(value: confirmedProgress).tint(.cyan)
                    if deviceTask == nil, !arrived {
                        if !previewDetail.isEmpty { PlannerText(previewDetail).font(.caption) }
                        Slider(value: $previewFraction, in: 0...1) { PlannerText("Preview route position") }
                            .onChange(of: previewFraction) { _, fraction in
                                let profile = mode == .driving ? drivingRoad?.profile(offset: speedOffset, reversed: reversed) : nil
                                let sample = profile?.position(at: fraction * duration)
                                let bus = mode == .bus ? BusSimulationSchedule(distance: route.distance)?.sample(at: fraction * duration) : nil
                                if let bus {
                                    previewDetail = bus.stop.map { "Simulated bus stop \($0) · waiting" } ?? "Simulated bus · 28 km/h"
                                } else if let sample {
                                    previewDetail = "\(Int(sample.1.rounded())) km/h · Road baseline \(Int(sample.2.rounded())) km/h"
                                }
                                let distanceFraction = bus?.fraction ?? fraction
                                let point = sample?.0 ?? RouteGeometry.coordinate(route.polyline, fraction: reversed ? 1 - distanceFraction : distanceFraction)
                                showPreviewPoint(point)
                            }
                    }
                    HStack(spacing: 8) {
                        statistic("Remaining", String(format: "%.1f km", route.distance * (1 - (mode == .bus ? busDistanceProgress : confirmedProgress)) / 1000))
                        statistic("Pace", paused || arrived || confirmedStart == nil ? "0 km/h" : "\(Int(livePace.rounded())) km/h")
                        statistic("Arrival", arrival.formatted(date: .omitted, time: .shortened))
                    }
                }
            }
            .listRowBackground(Color.clear)
            if !recents.isEmpty, deviceTask == nil {
                Section("Recent routes") {
                    Button("Clear recent routes", role: .destructive) { clearHistory = true }
                    ForEach(recents) { saved in
                        Menu(saved.destination) {
                            Button("Plan again") { loadSaved(saved) }
                            Button("Reverse endpoints") { loadSaved(saved, reverse: true) }
                            Button(saved.pinned == true ? "Unpin" : "Pin trip") {
                                var updated = saved
                                updated.pinned = saved.pinned != true
                                storeRecent(updated)
                            }
                        }
                    }
                }
                .listRowBackground(Color.clear)
            }
            }
            .scrollContentBackground(.hidden)
            .frame(height: collapsed ? 0 : nil)
            .clipped()
            .allowsHitTesting(!collapsed)
            .accessibilityHidden(collapsed)
            if route != nil || deviceTask != nil {
                HStack {
                if deviceTask != nil, confirmedStart != nil {
                    Button(paused ? "Resume" : "Pause") { paused.toggle() }
                        .buttonStyle(.bordered)
                } else if arrived {
                    Button("Return via same route") {
                        requestDeviceRoute(reverse: true)
                    }
                    .buttonStyle(.bordered)
                }
                Button {
                    if let deviceTask { stopRequested = true; deviceTask.cancel() }
                    else if arrived {
                        Task { await model.stopSimulation(); arrived = false; close() }
                    } else { requestDeviceRoute() }
                } label: {
                    Text(deviceTask == nil && !arrived ? "Start \(mode == .bus ? "bus simulation" : mode.rawValue.lowercased())" : "Stop & Restore")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(deviceTask == nil && !arrived ? MapControlPalette.glowingCyan : .red)
                .foregroundStyle(deviceTask == nil && !arrived ? Color.black : Color.white)
                .disabled(deviceTask == nil && isLoading)
                }
                .padding(8)
            }
        }
        .frame(height: plannerHeight)
        .foregroundStyle(MapControlPalette.glowingCyan)
        .tint(MapControlPalette.glowingCyan)
        .modifier(RoutePlannerGlassPanel())
        .environment(\.colorScheme, .dark)
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .padding(.horizontal, 8)
        .sheet(isPresented: $emergencyPresented) { EmergencyContactView().environmentObject(model) }
        .sheet(isPresented: $safetyPresented, onDismiss: runApprovedSafetyAction) {
            SafetyDestinationView(kind: safetyKind) { safetyApproved = true }.environmentObject(accounts)
        }
        .confirmationDialog("Clear recent routes?", isPresented: $clearHistory) {
            Button("Clear recent routes", role: .destructive) {
                recentData = (try? JSONEncoder().encode(recents.filter { $0.pinned == true })) ?? Data()
            }
        }
        .confirmationDialog("Until departure", isPresented: $choosingWaitingLocation, titleVisibility: .visible) {
            if let savedWaitingChoice {
                Button("Use saved waiting choice") { startDeviceRoute(waitingLocation: savedWaitingChoice) }
            }
            Button("Keep my real location") { startDeviceRoute(waitingLocation: .real) }
            Button("Hold the route origin") { startDeviceRoute(waitingLocation: .origin) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Choose the location your iPhone reports until the scheduled route starts.")
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("RoamEmergencyStop"))) { _ in
            stopRequested = false; deviceTask?.cancel(); waitingUntil = nil
        }
        .onChange(of: searchQuery) { _, query in search.update(query: query, region: region) }
        .onChange(of: deviceTask != nil) { _, active in routeActivityChanged(active) }
        .onChange(of: route != nil) { _, ready in
            if ready { collapsed = true }
        }
        .onDisappear {
            previewID = UUID(); variantID = UUID(); transitID = UUID()
            routeActivityChanged(false)
            deviceTask?.cancel()
            showRoute(nil)
            showPreviewPoint(nil)
        }
        .onChange(of: key) { _, _ in
            previewID = UUID(); variantID = UUID(); transitID = UUID()
            isLoading = false; openingTransit = false; drivingRoad = nil
            deviceTask?.cancel()
            route = nil
            variants = []
            variantIndex = 0
            arrived = false; arrivedAt = nil
            reversed = false
            confirmedProgress = 0
            showRoute(nil)
            showPreviewPoint(nil)
            playbackStart = nil
            errorMessage = nil
        }
    }

}
