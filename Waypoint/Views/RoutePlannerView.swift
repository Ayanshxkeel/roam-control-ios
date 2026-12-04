import MapKit
import SwiftUI
import UserNotifications

struct RoutePlannerView: View {
    @Environment(\.dynamicTypeSize) var dynamicTypeSize
    @Environment(\.verticalSizeClass) var verticalSizeClass
    @EnvironmentObject var model: AppModel
    @EnvironmentObject var accounts: AccountStore
    @AppStorage("pinAppearance") var pinAppearance = "mappin.circle.fill"
    @AppStorage("preferredTravelMode") var preferredTravelMode = "Driving"
    enum SafetyAction { case route(reverse: Bool), hold(SelectedCoordinate) }
    @State var pendingSafetyAction: SafetyAction?
    @State var safetyPresented = false
    @State var safetyApproved = false
    @State var collapsed = false
    @State var stopRequested = false
    let routeActivityChanged: (Bool) -> Void
    @State var deviceTask: Task<Void, Never>?
    @State var choosingWaitingLocation = false

    enum WaitingLocation: String, Codable { case real, origin }

    struct SavedRoute: Codable, Identifiable {
        var id = UUID()
        var origin: String
        var destination: String
        var mode: String
        var departure: Date
        var waitingLocation: WaitingLocation?
        var lastPoint: SelectedCoordinate?
        var speedOffset: Double?
        var customSpeed: Double?
        var pinned: Bool?
        var avoidHighways: Bool?
        var avoidTolls: Bool?
    }

    @AppStorage("interruptedRoute") var interruptedData = Data()
    @AppStorage("recentRoutes") var recentData = Data()
    @State var previewFraction = 0.0
    @State var paceReason = ""
    @State var previewDetail = ""
    @State var lastCheckpoint: Date?
    @State var waitingUntil: Date?
    @State var variants: [MKRoute] = []
    @State var variantIndex = 0
    @State var avoidHighways = false
    @State var avoidTolls = false
    @State var emergencyPresented = false
    @State var openingTransit = false
    @State var previewID = UUID()
    @State var variantID = UUID()
    @State var transitID = UUID()
    @State var lastAccepted: Date?
    @State var savedWaitingChoice: WaitingLocation?
    @State var stopEnabled = false
    @State var stopFraction = 0.5
    @State var stopMinutes = 2
    @State var clearHistory = false

    func storeRecent(_ saved: SavedRoute) {
        let other = recents.filter { $0.id != saved.id }
        let pinned = other.filter { $0.pinned == true }
        let regular = other.filter { $0.pinned != true }
        let list = saved.pinned == true
            ? [saved] + pinned + Array(regular.prefix(8))
            : pinned + [saved] + Array(regular.prefix(7))
        recentData = (try? JSONEncoder().encode(list)) ?? Data()
    }
    let showPreviewPoint: (CLLocationCoordinate2D?) -> Void

    var interrupted: SavedRoute? { try? JSONDecoder().decode(SavedRoute.self, from: interruptedData) }
    var recents: [SavedRoute] {
        (try? JSONDecoder().decode([SavedRoute].self, from: recentData)) ?? []
    }

    func coordinates(_ position: SelectedCoordinate) -> String {
        "\(position.latitude), \(position.longitude)"
    }

    func loadSaved(_ saved: SavedRoute, reverse: Bool = false, resume: Bool = false) {
        field = nil
        usesFixedOrigin = false
        locationOrigin = false
        startingPin = nil
        let start = resume ? saved.lastPoint.map(coordinates) ?? saved.origin : saved.origin
        origin = reverse ? saved.destination : start
        destination = reverse ? saved.origin : saved.destination
        locationOrigin = origin == "Current location"
        mode = TravelMode(rawValue: saved.mode) ?? .driving
        departure = reverse ? Date() : max(Date(), saved.departure)
        savedWaitingChoice = saved.waitingLocation
        speedOffset = saved.speedOffset ?? 0
        customPace = saved.customSpeed != nil
        speed = saved.customSpeed ?? 40
        avoidHighways = saved.avoidHighways ?? false
        avoidTolls = saved.avoidTolls ?? false
    }
    @StateObject var search = PlaceSearchController()
    @FocusState var field: Endpoint?
    @State var region = MKCoordinateRegion(.world)
    @State var deviceStatus: String?
    @State var confirmedStart: Date?
    @State var confirmedDuration = 0.0
    @State var confirmedProgress = 0.0
    @State var locationOrigin = false

    enum Endpoint: Hashable { case origin, destination }
    var searchQuery: String {
        switch field {
        case .origin: return origin
        case .destination: return destination
        case nil: return ""
        }
    }
    @State var origin = ""
    @State var usesFixedOrigin = false

    let close: () -> Void

    let showRoute: (MKPolyline?) -> Void

    init(routeActivityChanged: @escaping (Bool) -> Void = { _ in }, defaultOrigin: SelectedCoordinate? = nil, defaultDestination: SelectedCoordinate, preferredMode: String = "Driving", close: @escaping () -> Void, showPreviewPoint: @escaping (CLLocationCoordinate2D?) -> Void, showRoute: @escaping (MKPolyline?) -> Void) {
        _mode = State(initialValue: TravelMode(rawValue: preferredMode) ?? .driving)
        self.close = close
        self.routeActivityChanged = routeActivityChanged
        self.showRoute = showRoute
        self.showPreviewPoint = showPreviewPoint
        _region = State(initialValue: MKCoordinateRegion(center: defaultDestination.coreLocationCoordinate, latitudinalMeters: 30_000, longitudinalMeters: 30_000))
        _destination = State(initialValue: "\(defaultDestination.latitude), \(defaultDestination.longitude)")
        if let defaultOrigin {
            _origin = State(initialValue: "Active simulated location")
            _startingPin = State(initialValue: defaultOrigin.coreLocationCoordinate)
            _usesFixedOrigin = State(initialValue: true)
        }
    }
    @State var destination = ""
    @State var departure = Date()
    @State var mode = TravelMode.driving
    @State var playbackStart: Date?
    @State var startingPin: CLLocationCoordinate2D?
    @State var paused = false
    @State var reversed = false
    @State var arrived = false
    @State var arrivedAt: Date?

    enum TravelMode: String, CaseIterable, Identifiable {
        case driving = "Driving", walking = "Walking", cycling = "Cycling", bus = "Transit"
        var title: String { self == .bus ? "Bus simulation" : rawValue }
        var id: Self { self }
        var transport: MKDirectionsTransportType {
            switch self {
            case .driving, .bus: return .automobile
            case .walking: return .walking
            case .cycling: return .cycling
            }
        }
    }
    @State var customPace = false
    @State var speed = 40.0
    @State var speedOffset = 0.0
    @State var drivingRoad: DrivingRoad?
    @State var busDistanceProgress = 0.0
    @State var livePace = 0.0
    @State var route: MKRoute?
    @State var isLoading = false
    @State var errorMessage: String?

    struct PreviewKey: Equatable {
        let origin: String
        let destination: String
        let mode: TravelMode
        let avoidHighways: Bool
        let avoidTolls: Bool
    }

    var key: PreviewKey {
        PreviewKey(
            origin: origin.trimmingCharacters(in: .whitespacesAndNewlines),
            destination: destination.trimmingCharacters(in: .whitespacesAndNewlines),
            mode: mode, avoidHighways: avoidHighways, avoidTolls: avoidTolls
        )
    }

}
