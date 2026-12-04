import MapKit
import SwiftUI

extension MapSpoofView {
    var map: some View {
        MapReader { proxy in
            Map(position: $cameraPosition, interactionModes: .all, scope: mapControlScope) {
                communityAnnotations
                if let routePreviewPoint {
                    Marker("Route preview", coordinate: routePreviewPoint).tint(.orange)
                }
                if let plannedRouteLine {
                    MapPolyline(plannedRouteLine).stroke(.yellow, lineWidth: 6)
                    if let travelledRouteLine { MapPolyline(travelledRouteLine).stroke(.green, lineWidth: 7) }
                    if plannedRouteLine.pointCount > 0 {
                        Annotation("Starting point", coordinate: plannedRouteLine.points()[0].coordinate) {
                            PulsingMapPin(symbol: "flag.fill", color: .blue, pitch: mapPitch)
                        }
                    }
                }
                if let active = model.simulatedCoordinate,
                   active != selection {
                    Annotation("Active spoof", coordinate: active.coreLocationCoordinate) { PulsingMapPin(symbol: pinAppearance, color: .cyan, pitch: mapPitch) }
                }

                Annotation("Selected location", coordinate: selection.coreLocationCoordinate, anchor: .center) {
                    draggablePin(proxy: proxy)
                }
            }
            .mapStyle(mapAppearance == "Satellite" ? .imagery(elevation: .realistic) : (mapAppearance == "Hybrid" ? .hybrid(elevation: .realistic) : .standard(elevation: .realistic)))
            .mapControls {
                MapScaleView()
            }
            .coordinateSpace(name: "WaypointMap")
            .onTapGesture { point in
                if communityMode, accounts.canUseCommunity, accounts.communityMembers.contains(where: { member in
                    guard let coordinate = member.sharedCoordinate, let screen = proxy.convert(coordinate, to: .local) else { return false }
                    return abs(screen.x - point.x) < 65 && abs(screen.y - point.y) < 48
                }) { return }
                selectedCommunityMember = nil
                searchFocused = false
                guard pinDragOrigin == nil, Date().timeIntervalSince(lastPinDrag) > 0.3,
                      let coordinate = proxy.convert(point, from: .local) else { return }
                select(coordinate)
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                mapPitch = context.camera.pitch
                visibleRegion = context.region
                placeSearch.update(region: context.region)
            }
            .overlay(alignment: .topTrailing) {
                ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    MapCompass(scope: mapControlScope).tint(MapControlPalette.glowingCyan)
                    MapPitchToggle(scope: mapControlScope).tint(MapControlPalette.glowingCyan)
                    Button {
                        if let spoof = model.simulatedCoordinate {
                            mapLocator.cancel(); zoomToCurrent(spoof)
                        } else { mapLocator.locate() }
                    } label: {
                        Group {
                            if mapLocator.locating { ProgressView().tint(MapControlPalette.glowingCyan) }
                            else { Image(systemName: "location.fill").font(.system(size: 17, weight: .semibold)).foregroundStyle(MapControlPalette.glowingCyan).shadow(color: MapControlPalette.glowingCyan.opacity(0.5), radius: 3) }
                        }.frame(width: 44, height: 44).modifier(GlassShapePanel(shape: Circle()))
                    }.buttonStyle(.plain)
                    .disabled(mapLocator.locating && model.simulatedCoordinate == nil)
                    .accessibilityLabel(model.simulatedCoordinate == nil ? "Zoom to my device location" : "Zoom to my spoofed location")
                    Button { mapOptionsPresented = true; drivingPOV = false; searchFocused = false } label: {
                        Image(systemName: "map.fill").font(.system(size: 16, weight: .semibold)).foregroundStyle(MapControlPalette.glowingCyan).shadow(color: MapControlPalette.glowingCyan.opacity(0.5), radius: 3).frame(width: 44, height: 44).modifier(GlassShapePanel(shape: Circle()))
                    }.accessibilityLabel("Map controls")
                    Button { joystickPresented = false; searchFocused = false; isRoutePlannerExpanded = true } label: {
                        Image(systemName: "point.topleft.down.to.point.bottomright.curvepath").font(.system(size: 16, weight: .semibold)).foregroundStyle(MapControlPalette.glowingCyan).shadow(color: MapControlPalette.glowingCyan.opacity(0.5), radius: 3).frame(width: 44, height: 44).modifier(GlassShapePanel(shape: Circle()))
                    }.accessibilityLabel("Plan a route")
                    Button {
                        searchFocused = false
                        isRoutePlannerExpanded = false
                        joystickPresented.toggle()
                        if joystickPresented {
                            let point = model.simulatedCoordinate ?? selection
                            cameraPosition = .camera(MapCamera(centerCoordinate: point.coreLocationCoordinate, distance: 100, heading: 0, pitch: 0))
                        }
                    } label: {
                        Image(systemName: "dot.circle.and.hand.point.up.left.fill").font(.system(size: 16, weight: .semibold)).foregroundStyle(MapControlPalette.glowingCyan).shadow(color: MapControlPalette.glowingCyan.opacity(0.5), radius: 3).frame(width: 44, height: 44).modifier(ClearGlassPanel(cornerRadius: 22))
                    }.accessibilityLabel("Walking joystick").disabled(routeIsActive || model.isCellularLaunchRunning)
                    Button { joystickPresented = false; flightPresented = true } label: {
                        Image(systemName: "airplane").font(.system(size: 16, weight: .semibold)).foregroundStyle(MapControlPalette.glowingCyan).shadow(color: MapControlPalette.glowingCyan.opacity(0.5), radius: 3).frame(width: 44, height: 44).modifier(ClearGlassPanel(cornerRadius: 22))
                    }.accessibilityLabel("Flight simulation").disabled(routeIsActive)
                    Button { joystickPresented = false; emergencyPresented = true } label: {
                        Text("SOS").font(.system(size: 12, weight: .bold)).foregroundStyle(.red).frame(width: 44, height: 44).modifier(ClearGlassPanel(cornerRadius: 22))
                    }.accessibilityLabel("Emergency contact and restore")
                    AccountMenu().environmentObject(accounts)

                }.padding(.vertical, 12).padding(.horizontal, 8)
                }.frame(width: 64).scrollBounceBehavior(.basedOnSize)
            }
        }
    }

    func zoomToCurrent(_ coordinate: SelectedCoordinate) {
        drivingPOV = false
        withAnimation(.easeInOut(duration: 0.4)) {
            cameraPosition = .camera(MapCamera(centerCoordinate: coordinate.coreLocationCoordinate, distance: 300, heading: 0, pitch: mapPitch))
        }
    }

    @MapContentBuilder var communityAnnotations: some MapContent {
                if communityMode && accounts.canUseCommunity {
                    ForEach(accounts.communityMembers) { member in
                        if let point = member.sharedCoordinate {
                            Annotation(member.username, coordinate: point) {
                                Button { selectedCommunityMember = member.id } label: {
                                    VStack(spacing: 3) {
                                        ProfileAvatar(photo: member.profile_photo, size: 38)
                                            .overlay(Circle().stroke(member.is_spoofing == true ? .orange : .cyan, lineWidth: 3))
                                            .shadow(radius: 3)
                                        Text(member.username).font(.caption.weight(.semibold)).lineLimit(1)
                                            .padding(.horizontal, 5).padding(.vertical, 2).modifier(GlassShapePanel(shape: Capsule()))
                                        if !member.appearsActive(at: Date()) { Text("Last known").font(.caption2).padding(2).modifier(GlassShapePanel(shape: Capsule())) }
                                    }.frame(maxWidth: 120)
                                }.buttonStyle(.plain).accessibilityLabel("Community member \(member.username), approximate area")
                            }.annotationTitles(.hidden)
                        }
                    }
                }

    }

    var styledPin: some View {
        PulsingMapPin(symbol: pinAppearance, color: .red, pitch: mapPitch)
    }

    func draggablePin(proxy: MapProxy) -> some View {
        styledPin
        .contentShape(Circle())
        .gesture(
            DragGesture(minimumDistance: 8, coordinateSpace: .named("WaypointMap"))
                .onChanged { value in
                    if pinDragOrigin == nil {
                        pinDragOrigin = proxy.convert(selection.coreLocationCoordinate, to: .local)
                    }
                    guard let origin = pinDragOrigin,
                          let coordinate = proxy.convert(CGPoint(x: origin.x + value.translation.width, y: origin.y + value.translation.height), from: .local) else { return }
                    lastPinDrag = Date()
                    select(coordinate)
                }
                .onEnded { _ in pinDragOrigin = nil; lastPinDrag = Date() }
        )
        .accessibilityLabel("Selected location pin")
        .accessibilityHint("Drag to choose a simulated location")
    }
}
