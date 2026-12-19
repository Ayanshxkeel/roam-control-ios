import MapKit
import SwiftUI

extension MapSpoofView {
    var baseContent: some View {
        map.overlay(alignment: .top) {
            transientBanners
        }.safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 4) {
                searchHeader
                if isSearchPresented {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) { searchSuggestions }
                            .padding(12)
                    }.frame(maxHeight: 220).modifier(ClearGlassPanel(cornerRadius: 18))
                }
                communityMapHeader

            }
            .padding(.top, 4)
            .padding(.horizontal, 10)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isRoutePlannerExpanded {
                RoutePlannerView(routeActivityChanged: { routeIsActive = $0 }, defaultOrigin: model.simulatedCoordinate, defaultDestination: selection, preferredMode: preferredTravelMode, close: {
                    isRoutePlannerExpanded = false
                    routePreviewPoint = nil
                }, showPreviewPoint: { routePreviewPoint = $0 }, showRoute: { line in
                    plannedRouteLine = line
                    travelledRouteLine = nil
                    if let line { cameraPosition = .rect(line.boundingMapRect.insetBy(dx: -500, dy: -500)) }
                })
            } else if !joystickPresented {
                controls
            }
        }
        .overlay(alignment: .bottomLeading) {
            if joystickPresented {
                WalkingJoystickView(selected: selection, close: { joystickPresented = false })
                    .environmentObject(model).environmentObject(accounts)
                    .padding(.leading, 12).padding(.bottom, 8)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $emergencyPresented) { EmergencyContactView().environmentObject(model) }
        .sheet(isPresented: $flightPresented) { FlightPlannerView(origin: model.simulatedCoordinate, destination: selection, showRoute: { plannedRouteLine = $0 }).environmentObject(model).environmentObject(accounts) }
        .sheet(isPresented: $safetyDestinationPresented, onDismiss: startApprovedSpoof) {
            SafetyDestinationView(kind: "fixed") { approvedSafetyDestination = true }.environmentObject(accounts)
        }
         .sheet(isPresented: $communityMapPresented, onDismiss: { if !accounts.canUseCommunity { communityMode = false } }) {
            CommunityMapView(onAccessGranted: { communityMode = true; communityBannerDismissed = false; communityPinStatusDismissed = false; communityMapPresented = false })
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("RoamOpenCommunity"))) { _ in
            selectCommunityMap()
        }
        .onChange(of: accounts.communityMembers.map(\.id)) { _, _ in focusCommunityIfNeeded() }
        .onChange(of: accounts.canUseCommunity) { _, allowed in
            if !allowed { selectedCommunityMember = nil }
        }
        .task(id: "\(phase)-\(communityMode)-\(accounts.canUseCommunity)") {
            guard phase == .active else { return }
            while !Task.isCancelled, communityMode, accounts.canUseCommunity {
                await accounts.loadCommunity()
                focusCommunityIfNeeded()
                do { try await Task.sleep(for: .seconds(15)) } catch { return }
            }
        }
        .sheet(isPresented: $mapOptionsPresented, onDismiss: applyMapAction) {
            MapOptionsView(mapAppearance: $mapAppearance, pinAppearance: $pinAppearance, drivingPOV: $drivingPOV,
                           canLookAroundCurrent: model.simulatedCoordinate != nil, canChangeTravelMode: !routeIsActive && !model.isChangingSimulation && !model.isCellularLaunchRunning) { action in
                pendingMapAction = action
                mapOptionsPresented = false
            }.presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $lookAroundPresented) {
            PinLookAroundView(followsCurrent: lookAroundFollowsCurrent, selectedPin: lookAroundPin ?? selection).environmentObject(model)
        }
        .onChange(of: drivingPOV) { _, _ in lastCameraPoint = nil }
        .onChange(of: model.simulatedCoordinate) { _, point in
            if routeIsActive, Date().timeIntervalSince(lastTrailUpdate) >= 0.5, let point, let line = plannedRouteLine {
                lastTrailUpdate = Date()
                travelledRouteLine = RouteGeometry.covered(line, to: point.coreLocationCoordinate)
            }
            guard drivingPOV, !mapOptionsPresented, let point else { return }
            let next = point.coreLocationCoordinate
            let previous = lastCameraPoint ?? next
            if let last = lastCameraPoint,
               CLLocation(latitude: last.latitude, longitude: last.longitude).distance(from: CLLocation(latitude: next.latitude, longitude: next.longitude)) < 2 { return }
            lastCameraPoint = next
            let a = previous.latitude * .pi / 180, b = next.latitude * .pi / 180
            let d = (next.longitude - previous.longitude) * .pi / 180
            let heading = atan2(sin(d) * cos(b), cos(a) * sin(b) - sin(a) * cos(b) * cos(d)) * 180 / .pi
            cameraPosition = .camera(MapCamera(centerCoordinate: next, distance: 160, heading: heading, pitch: 65))
        }
        .sheet(isPresented: Binding(
            get: { model.isCellularStartPresented && !flightPresented },
            set: { if !flightPresented { model.isCellularStartPresented = $0 } }
        )) {
            CellularStartView()
                .environmentObject(model)
        }
    }

    var transientBanners: some View {
        VStack(spacing: 6) {
                if communityMode && accounts.canUseCommunity && !communityPinStatusDismissed {
                    SwipeDismissBanner(onDismiss: { communityPinStatusDismissed = true }) {
                        communityPinStatus
                    }
                }
                if communityMode {
                    if !communityBannerDismissed {
                        SwipeDismissBanner(onDismiss: { communityBannerDismissed = true }) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Label("Community map", systemImage: "person.3.fill").font(.subheadline.bold())
                                    Spacer()
                                    Button { communityBannerDismissed = true } label: { Image(systemName: "xmark") }.accessibilityLabel("Dismiss Community map notice")
                                }
                                if accounts.canUseCommunity {
                                    Text("Approximate shared locations · Regular map hides these pins. Leave Community map in your profile to stop sharing.").font(.caption)
                                    if accounts.needsCommunityRetentionConsent {
                                        Button("Review last-known sharing") { communityMapPresented = true }
                                    }
                                } else {
                                    Text(accounts.profile?.community_blocked == true ? "Community access is currently unavailable. Location and route controls remain available." : "Join to see other people who share their location. Location and route controls remain available.").font(.caption)
                                    Button("Community map access") { communityMapPresented = true }
                                }
                            }.padding(12).modifier(NotificationGlassPanel(cornerRadius: 16))
                        }
                    }
                    if accounts.canUseCommunity, let member = accounts.communityMembers.first(where: { $0.id == selectedCommunityMember }) {
                        HStack {
                            ProfileAvatar(photo: member.profile_photo, size: 36)
                            VStack(alignment: .leading) {
                                Text(member.username).font(.headline)
                                Text(member.is_spoofing == true ? "Simulated area · approximate" : "Device-reported area · approximate").font(.caption)
                                if let date = member.locationReportDate {
                                    Text("Last shared: \(date.formatted(date: .abbreviated, time: .standard))").font(.caption2).foregroundStyle(.secondary)
                                }
                                if !member.appearsActive(at: Date()) { Text("Last known · not updating live").font(.caption2).foregroundStyle(.secondary) }
                            }
                            Spacer()
                            Button { selectedCommunityMember = nil } label: { Image(systemName: "xmark") }.accessibilityLabel("Close community profile")
                        }.padding(10).modifier(NotificationGlassPanel(cornerRadius: 16))
                    }
                }
                if let event = displayedEvent {
                    SwipeDismissBanner(onDismiss: { if displayedEvent?.id == event.id { dismissEventBanner() } }) {
                        eventBanner(event)
                    }.id(event.id)
                }
                if let active = model.simulatedCoordinate, !activeBannerDismissed {
                    SwipeDismissBanner(onDismiss: { activeBannerDismissed = true }) {
                        activeBanner(active)
                    }
                }
        }
        .padding(.horizontal, 10).padding(.top, 4)
        .clipped()
    }

    func startApprovedSpoof() {
        guard accounts.profile != nil, approvedSafetyDestination, let point = pendingSpoofCoordinate else { pendingSpoofCoordinate = nil; return }
        approvedSafetyDestination = false; pendingSpoofCoordinate = nil
        if model.simulatedCoordinate != nil { Task { await model.startSimulation(at: point) } }
        else { model.beginAdaptiveLaunch(at: point) }
    }

    func selectCommunityMap() {
        communityMode = true
        communityDidFrame = false
        communityBannerDismissed = false
        communityPinStatusDismissed = false
        if !accounts.canUseCommunity || accounts.needsCommunityRetentionConsent { communityMapPresented = true }
    }

    var searchHeader: some View {
        HStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(RoamStyle.aqua)
                TextField("Search places or addresses", text: $searchText)
                    .focused($searchFocused).submitLabel(.search)
                    .autocorrectionDisabled()
                    .accessibilityLabel("Search places or addresses")
                if !searchText.isEmpty {
                    Button { searchText = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }.accessibilityLabel("Clear search")
                }
                if isSearching { ProgressView().controlSize(.small) }
            }.padding(.horizontal, 12).frame(height: 44).modifier(GlassShapePanel(shape: Capsule()))
            Button { searchFocused = false; model.isSetupPresented = true } label: {
                Image(systemName: "slider.horizontal.3")
                    .foregroundStyle(model.isReady ? RoamStyle.aqua : Color.white)
                    .frame(width: 44, height: 44).modifier(GlassShapePanel(shape: Circle()))
            }.accessibilityLabel("Settings")
        }
    }

    var communityPinStatus: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                if accounts.communityLoading { ProgressView().controlSize(.small) }
                Text("\(accounts.communityMembers.count) shared pins").font(.caption.weight(.semibold))
                Spacer()
                Button("Refresh") { Task { await accounts.loadCommunity(); focusCommunityIfNeeded() } }.disabled(accounts.communityLoading)
                if !accounts.communityMembers.isEmpty { Button("Show pins") { fitCommunityPins() } }
            }
            if !accounts.communityError.isEmpty {
                Text(accounts.communityError).font(.caption2).foregroundStyle(.orange)
            } else if accounts.communityMembers.isEmpty && !accounts.communityLoading {
                Text("No shared locations yet. Other members must join and publish a location; allowing Community access alone does not create a pin.").font(.caption2).foregroundStyle(.secondary)
            }
            if accounts.profile?.is_owner == false, accounts.canShareLocation {
                Text(model.simulatedCoordinate == nil && sharingTracker.coordinate == nil ? sharingTracker.status : accounts.sharingStatus).font(.caption2).foregroundStyle(.secondary)
            }
        }.padding(10).modifier(NotificationGlassPanel(cornerRadius: 14))
    }

    func focusCommunityIfNeeded() {
        guard communityMode, accounts.canUseCommunity, !communityDidFrame, !routeIsActive, !isRoutePlannerExpanded,
              !drivingPOV, !mapHasUserSelection, !isSearchPresented, !accounts.communityMembers.isEmpty else { return }
        fitCommunityPins()
    }

    func fitCommunityPins() {
        guard communityMode, accounts.canUseCommunity else { return }
        let points = accounts.communityMembers.compactMap(\.sharedCoordinate)
        guard let first = points.first else { return }
        communityDidFrame = true
        drivingPOV = false
        withAnimation(.easeInOut(duration: 0.4)) {
            if points.count == 1 {
                cameraPosition = .region(MKCoordinateRegion(center: first, latitudinalMeters: 2500, longitudinalMeters: 2500))
            } else {
                let bounds = points.reduce(MKMapRect.null) { rect, point in
                    rect.union(MKMapRect(origin: MKMapPoint(point), size: MKMapSize(width: 1, height: 1)))
                }
                cameraPosition = .rect(bounds.insetBy(dx: -15000, dy: -15000))
            }
        }
    }

    var communityMapHeader: some View {
        CommunityMapHeader(communitySelected: communityMode, selectRegular: {
            communityMode = false
            selectedCommunityMember = nil
        }, selectCommunity: selectCommunityMap)
    }

    func applyMapAction() {
        guard let action = pendingMapAction else { return }
        pendingMapAction = nil
        switch action {
        case .travel(let symbol):
            joystickPresented = false
            guard !routeIsActive, let mode = TravelPin.mode(for: symbol) else { return }
            preferredTravelMode = mode
            if mode == "Flight" {
                isRoutePlannerExpanded = false; flightPresented = true
            } else { isRoutePlannerExpanded = true }
        case .selectedLookAround:
            lookAroundFollowsCurrent = false; lookAroundPin = selection; lookAroundPresented = true
        case .currentLookAround:
            lookAroundFollowsCurrent = true; lookAroundPresented = true
        case .zoom:
            drivingPOV = false
            cameraPosition = .camera(MapCamera(centerCoordinate: selection.coreLocationCoordinate, distance: 180, heading: 0, pitch: 45))
        }
    }

    var searchAwareContent: some View {
        baseContent
        .onSubmit(of: .search) {
            searchSubmittedText()
        }
        .onChange(of: searchFocused) { _, focused in isSearchPresented = focused }
        .onChange(of: searchText) { _, query in
            guard isSearchPresented else { return }

            if isSearching {
                searchTask?.cancel()
                placeSearch.cancelAll()
                searchOperationID = nil
                isSearching = false
            }
            placeSearch.update(query: query, region: visibleRegion)
        }
        .onChange(of: isSearchPresented) { _, presented in
            if presented {
                placeSearch.update(query: searchText, region: visibleRegion)
            } else {
                searchFocused = false
                placeSearch.clearSuggestions()
            }
        }
        .confirmationDialog(
            "Switch this spoof to cellular?",
            isPresented: $isCellularHandoffConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Prepare cellular handoff") {
                model.armCellularHandoff()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The local VPN must still be connected, Airplane Mode must be ON, and Wi-Fi must be OFF. After tapping Prepare, wait until Roam Control says “Turn Airplane Mode off now”, then switch it off in Control Center while keeping Wi-Fi off.")
        }
        .confirmationDialog(
            "Resume location updates?",
            isPresented: $isKeepaliveResumeConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("Resume keepalive") {
                model.resumeSimulationAfterHandoffFailure()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Before resuming, enable Airplane Mode again with Wi-Fi off, or connect to a Wi-Fi network. Resuming while cellular is the only active interface can end the developer session.")
        }
    }

    var searchSuggestions: some View {
        Group {
            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let favorite = try? JSONDecoder().decode(SelectedCoordinate.self, from: favoritePinData) {
                Button {
                    select(favorite.coreLocationCoordinate)
                    isSearchPresented = false
                } label: {
                    Label(favoritePinName.isEmpty ? "Favorite pin" : favoritePinName, systemImage: "star.fill")
                }
            }
            if searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
               let recent = model.lastSimulatedLocation {
                Button {
                    select(recent.coreLocationCoordinate)
                    isSearchPresented = false
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("Last simulated location", systemImage: "clock.arrow.circlepath")
                        Text(String(format: "%.5f, %.5f", recent.latitude, recent.longitude))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .disabled(model.isCellularHandoffInProgress)
            }
            if placeSearch.isCompleting && placeSearch.suggestions.isEmpty {
                HStack(spacing: 10) {
                    ProgressView()
                    Text("Finding places…")
                        .foregroundStyle(.secondary)
                }
            }

            ForEach(placeSearch.suggestions) { suggestion in
                Button {
                    selectSuggestion(suggestion)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "mappin.and.ellipse")
                            .foregroundStyle(.red)
                            .frame(width: 24)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(suggestion.title)
                                .foregroundStyle(.primary)

                            if !suggestion.subtitle.isEmpty {
                                Text(suggestion.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(model.isCellularHandoffInProgress)
            }

            if placeSearch.completionFailed,
               !searchText.isEmpty,
               placeSearch.suggestions.isEmpty {
                Label("Suggestions temporarily unavailable", systemImage: "wifi.exclamationmark")
                    .foregroundStyle(.secondary)
            }
        }
    }

}
