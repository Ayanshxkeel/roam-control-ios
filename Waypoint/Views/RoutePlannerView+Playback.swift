import MapKit
import SwiftUI
import UserNotifications

extension RoutePlannerView {
    var plannerHeight: CGFloat {
        let normal: CGFloat = dynamicTypeSize.isAccessibilitySize ? (collapsed ? 220 : 460) : (collapsed ? 160 : 360)
        return verticalSizeClass == .compact && !collapsed ? min(normal, 260) : normal
    }

    var compactStats: some View {
        VStack(spacing: 8) {
            if let route {
                ProgressView(value: confirmedProgress).tint(.cyan)
                HStack {
                    statistic("Speed", paused || arrived || confirmedStart == nil ? "0 km/h" : "\(Int(livePace.rounded())) km/h")
                    statistic("Distance", String(format: "%.1f km", route.distance / 1000))
                }
                HStack {
                    statistic("Time left", Duration.seconds(max(0, (confirmedStart == nil ? estimatedDuration(for: route) : confirmedDuration) * (1 - confirmedProgress))).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated)))
                    statistic("Remaining", String(format: "%.1f km", route.distance * (1 - (mode == .bus ? busDistanceProgress : confirmedProgress)) / 1000))
                }
            } else { PlannerText(deviceStatus ?? "Preparing route…") }
        }.padding(.horizontal, 16)
    }

    func statistic(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            PlannerText(label).font(.caption)
            PlannerText(value).font(.subheadline.bold()).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .modifier(ClearGlassPanel(cornerRadius: 12))
    }

    func estimatedDuration(for route: MKRoute) -> Double {
        if mode == .driving, let drivingRoad {
            return drivingRoad.profile(offset: speedOffset, reversed: reversed).duration
        }
        if mode == .bus { return BusSimulationSchedule(distance: route.distance)?.duration ?? route.expectedTravelTime }
        return customPace ? route.distance / (speed / 3.6) : route.expectedTravelTime
    }

    var safetyKind: String {
        if case .hold = pendingSafetyAction { return "fixed" }
        return mode == .bus ? "driving" : mode.rawValue.lowercased()
    }
    func requestDeviceRoute(reverse: Bool = false) {
        guard !isLoading, route != nil, deviceTask == nil else { return }
        pendingSafetyAction = .route(reverse: reverse); safetyApproved = false; safetyPresented = true
    }
    func runApprovedSafetyAction() {
        guard accounts.profile != nil, safetyApproved, let action = pendingSafetyAction else { pendingSafetyAction = nil; return }
        safetyApproved = false; pendingSafetyAction = nil
        switch action {
        case .hold(let point):
            Task { await model.startSimulation(at: point); if model.simulatedCoordinate == point { interruptedData = Data() } }
        case .route(let reverse):
            if reverse { reversed.toggle() }
            launchApprovedRoute()
        }
    }
    func launchApprovedRoute() {
        if departure > Date() {
            choosingWaitingLocation = true
        } else {
            startDeviceRoute()
        }
    }

    func routeSession(at coordinate: SelectedCoordinate) async -> UUID? {
        if let current = model.simulationSessionID { return current }
        return await model.startSimulationSession(at: coordinate)
    }

    func startDeviceRoute(waitingLocation: WaitingLocation? = nil) {
        guard let route, !isLoading else { return }
        let start = max(Date(), departure)
        let profile = mode == .driving ? drivingRoad?.profile(offset: speedOffset, reversed: reversed) : nil
        let bus = mode == .bus ? BusSimulationSchedule(distance: route.distance) : nil
        let duration = bus?.duration ?? profile?.duration ?? (customPace ? route.distance / (speed / 3.6) : route.expectedTravelTime)
        guard duration.isFinite, duration > 0 else {
            errorMessage = "This route has no usable travel duration. Preview another route or check your speed settings."
            return
        }
        let displayPoints = (0..<route.polyline.pointCount).map { route.polyline.points()[$0].coordinate }
        showRoute(MKPolyline(coordinates: reversed ? Array(displayPoints.reversed()) : displayPoints, count: displayPoints.count))
        preferredTravelMode = mode.rawValue
        if let symbol = TravelPin.symbol(for: mode.rawValue) { pinAppearance = symbol }
        stopRequested = false
        arrived = false; arrivedAt = nil
        paused = false
        confirmedProgress = 0; busDistanceProgress = 0
        playbackStart = start
        deviceStatus = start > Date() ? "Waiting for departure" : "Connecting to device"
        let source = usesFixedOrigin ? startingPin.map { coordinates(SelectedCoordinate($0)) } ?? self.origin : self.origin
        let stopAt = stopEnabled ? duration * stopFraction : nil
        let stopDuration = Double(stopMinutes * 60)
        var saved = SavedRoute(origin: reversed ? destination : source, destination: reversed ? source : destination,
                               mode: mode.rawValue, departure: start, waitingLocation: waitingLocation,
                               speedOffset: speedOffset, customSpeed: customPace ? speed : nil)
        saved.avoidHighways = avoidHighways; saved.avoidTolls = avoidTolls
        interruptedData = (try? JSONEncoder().encode(saved)) ?? Data()
        waitingUntil = start > Date() ? start : nil
        if let waitingUntil {
            Task {
                let center = UNUserNotificationCenter.current()
                guard (try? await center.requestAuthorization(options: [.alert, .sound])) == true,
                      self.waitingUntil == waitingUntil, waitingUntil.timeIntervalSinceNow > 0 else { return }
                let content = UNMutableNotificationContent()
                content.title = "Route departure"
                content.body = "Open Roam Control to check your route."
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, waitingUntil.timeIntervalSinceNow), repeats: false)
                try? await center.add(UNNotificationRequest(identifier: "route-departure", content: content, trigger: trigger))
            }
        }
        showPreviewPoint(nil)
        deviceTask = Task { @MainActor in
            var ownedSession: UUID?
            defer {
                confirmedStart = nil
                waitingUntil = nil
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["route-departure"])
                deviceTask = nil
                playbackStart = nil
                if stopRequested { self.route = nil; showRoute(nil); close() }
            }
            do {
                guard let first = profile?.position(at: 0)?.0 ?? playbackCoordinate(at: start, duration: duration)
                else { return }
                let origin = SelectedCoordinate(first)
                saved.lastPoint = origin
                lastCheckpoint = nil
                if start > Date(), let waitingLocation {
                    switch waitingLocation {
                    case .real:
                        if model.simulationSessionID != nil {
                            await model.stopSimulation()
                            guard model.simulationSessionID == nil, model.isReady else {
                                deviceStatus = "Couldn’t confirm your real location. Check the connection."
                                return
                            }
                        }
                        deviceStatus = "Waiting for departure · real location"
                    case .origin:
                        deviceStatus = "Connecting to hold the origin"
                        guard let session = await routeSession(at: origin), model.simulationSessionID == session else {
                            deviceStatus = "Couldn’t hold the origin. Check pairing in Settings."
                            return
                        }
                        ownedSession = session
                        if !Task.isCancelled {
                            let accepted = await model.updateRoutePosition(origin, session: session)
                            if !accepted {
                                if model.simulationSessionID == session {
                                    await model.stopSimulation()
                                }
                                deviceStatus = "Couldn’t hold the origin. Check the connection."
                                return
                            }
                            model.rememberSimulatedLocation(origin)
                            model.beginResendLoop(for: session)
                            deviceStatus = "Waiting for departure · holding origin"
                        }
                    }
                    try Task.checkCancellation()
                    try await Task.sleep(for: .seconds(max(0, start.timeIntervalSinceNow)))
                }
                try Task.checkCancellation()
                if let ownedSession, model.simulationSessionID != ownedSession {
                    deviceStatus = "Origin hold was interrupted. Start the route again."
                    return
                }
                deviceStatus = "Connecting to device"
                guard let session = await routeSession(at: SelectedCoordinate(first)), model.simulationSessionID == session else {
                    deviceStatus = "Couldn’t start the device route. Check pairing in Settings."
                    return
                }
                ownedSession = session
                let actualStart = Date()
                playbackStart = actualStart
                confirmedStart = actualStart
                confirmedDuration = duration
                confirmedProgress = 0
                deviceStatus = "Device session active"
                var elapsed = 0.0
                var stopRelease: ContinuousClock.Instant?
                var servedStop = false
                var lastTick = ContinuousClock.now
                while !Task.isCancelled && model.simulationSessionID == session {
                    let tick = ContinuousClock.now
                    let interval = (tick - lastTick).components
                    lastTick = tick
                    if !paused, stopRelease == nil { elapsed += Double(interval.seconds) + Double(interval.attoseconds) / 1e18 }
                    if let stopAt, elapsed >= stopAt, !servedStop {
                        elapsed = stopAt
                        stopRelease = tick.advanced(by: .seconds(stopDuration))
                        servedStop = true
                    }
                    if let release = stopRelease, tick >= release { stopRelease = nil }
                    deviceStatus = stopRelease != nil ? "Timed stop · holding location"
                        : (paused ? "Paused · holding location" : "Device session active")
                    let sample = profile?.position(at: elapsed)
                    let busSample = bus?.sample(at: elapsed)
                    let busPoint = busSample.flatMap { RouteGeometry.coordinate(route.polyline, fraction: reversed ? 1 - $0.fraction : $0.fraction) }
                    guard let point = busPoint ?? sample?.0 ?? playbackCoordinate(at: actualStart.addingTimeInterval(elapsed), duration: duration),
                          await model.updateRoutePosition(SelectedCoordinate(point), session: session)
                    else {
                        deviceStatus = "Device updates stopped. Check the connection."
                        break
                    }
                    lastAccepted = Date()
                    let nextPace = paused || stopRelease != nil ? 0 : (busSample?.speed ?? sample?.1 ?? route.distance / duration * 3.6)
                    if paused { paceReason = "Holding position" }
                    else if nextPace < livePace - 0.1 { paceReason = "Braking" }
                    else if nextPace > livePace + 0.1 { paceReason = "Accelerating" }
                    else { paceReason = "Cruising" }
                    if let sample { paceReason += " · Road baseline \(Int(sample.2.rounded())) km/h" }
                    if let busSample {
                        busDistanceProgress = busSample.fraction
                        if let stop = busSample.stop {
                            paceReason = stop == 0 ? "Simulated boarding wait" : "Simulated bus stop \(stop)"
                            deviceStatus = paceReason
                        } else { paceReason = paused ? "Paused" : "Simulated bus · driving" }
                    }
                    livePace = nextPace
                    if lastCheckpoint.map({ Date().timeIntervalSince($0) >= 5 }) ?? true {
                        saved.lastPoint = SelectedCoordinate(point)
                        interruptedData = (try? JSONEncoder().encode(saved)) ?? Data()
                        lastCheckpoint = Date()
                    }
                    confirmedProgress = min(1, elapsed / duration)
                    confirmedStart = Date().addingTimeInterval(-elapsed)
                    if confirmedProgress >= 1 {
                        deviceStatus = "Arrived · holding location"
                        arrived = true; arrivedAt = Date()
                        storeRecent(saved)
                        interruptedData = Data()
                        model.rememberSimulatedLocation(SelectedCoordinate(point))
                        model.beginResendLoop(for: session)
                        return
                    }
                    try await Task.sleep(for: .milliseconds(100))
                }
            } catch {
                deviceStatus = "Route stopped"
            }
            if let ownedSession, model.simulationSessionID == ownedSession {
                await model.stopSimulation(expectedSession: ownedSession)
            }
            if Task.isCancelled { interruptedData = Data() }
        }
    }

    func playbackCoordinate(at date: Date, duration scheduledDuration: Double? = nil) -> CLLocationCoordinate2D? {
        guard let route, let playbackStart, date >= playbackStart else { return nil }
        let duration = scheduledDuration ?? (customPace ? route.distance / (speed / 3.6) : route.expectedTravelTime)
        guard duration > 0, route.polyline.pointCount > 1 else { return nil }
        let progress = min(1, date.timeIntervalSince(playbackStart) / duration)
        let fraction = reversed ? 1 - progress : progress
        let points = route.polyline.points()
        let count = route.polyline.pointCount
        let length = (1..<count).reduce(0.0) { $0 + points[$1 - 1].distance(to: points[$1]) }
        var remaining = fraction * length
        for index in 1..<count {
            let first = points[index - 1]
            let last = points[index]
            let segment = first.distance(to: last)
            if segment > 0, remaining <= segment {
                let progress = remaining / segment
                return MKMapPoint(x: first.x + (last.x - first.x) * progress,
                                  y: first.y + (last.y - first.y) * progress).coordinate
            }
            remaining -= segment
        }
        return points[count - 1].coordinate
    }

    func find(_ address: String) async throws -> MKMapItem {
        if address == "Active simulated location", let startingPin {
            return MKMapItem(placemark: MKPlacemark(coordinate: startingPin))
        }
        if address == "Current location" { return MKMapItem.forCurrentLocation() }
        let pieces = address.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        if pieces.count == 2, let lat = Double(pieces[0]), let lon = Double(pieces[1]) {
            let coordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            if CLLocationCoordinate2DIsValid(coordinate) {
                return MKMapItem(placemark: MKPlacemark(coordinate: coordinate))
            }
        }
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = address
        guard let result = try await MKLocalSearch(request: request).start().mapItems.first else {
            throw URLError(.resourceUnavailable)
        }
        return result
    }

    func openTransit() {
        openingTransit = true
        let input = key
        let operation = UUID(); transitID = operation
        Task { @MainActor in
            defer { if transitID == operation { openingTransit = false } }
            do {
                async let start = find(input.origin)
                async let end = find(input.destination)
                let items = try await [start, end]
                guard transitID == operation, input == key else { return }
                MKMapItem.openMaps(with: items, launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeTransit])
            } catch { if transitID == operation { errorMessage = "Couldn’t open transit directions: " + error.localizedDescription } }
        }
    }

    @MainActor
    func preview(_ input: PreviewKey) async {
        let operation = UUID(); previewID = operation; variantID = UUID()
        defer { if previewID == operation { isLoading = false } }
        errorMessage = nil
        do {
            async let start = find(input.origin)
            async let end = find(input.destination)
            let request = MKDirections.Request()
            request.source = try await start
            request.destination = try await end
            request.transportType = input.mode.transport
            request.requestsAlternateRoutes = true
            if input.mode == .driving || input.mode == .bus {
                request.highwayPreference = input.mode == .bus || input.avoidHighways ? .avoid : .any
                request.tollPreference = input.avoidTolls ? .avoid : .any
            }
            let options = try await MKDirections(request: request).calculate().routes
            guard let result = options.first else {
                throw URLError(.resourceUnavailable)
            }
            guard previewID == operation, input == key else { return }
            let road = input.mode == .driving ? await DrivingRoad.load(result.polyline) : nil
            guard previewID == operation, input == key else { return }
            drivingRoad = road
            variantIndex = 0
            variants = options
            route = result
            showRoute(result.polyline)
        } catch {
            guard previewID == operation, input == key else { return }
            errorMessage = "Couldn’t load directions. Check the addresses and try again."
        }
    }
}
