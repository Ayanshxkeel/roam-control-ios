import Foundation

enum WalkingMovement {
    /// Geodesic displacement; north is 0 degrees, east is 90 degrees.
    static func step(from point: SelectedCoordinate, metres: Double, bearing: Double) -> SelectedCoordinate {
        guard point.isValid, metres.isFinite, metres >= 0, bearing.isFinite else { return point }
        let angle = metres / 6_371_000
        let direction = bearing * .pi / 180
        let latitude = point.latitude * .pi / 180, longitude = point.longitude * .pi / 180
        let nextLat = asin(min(1, max(-1, sin(latitude)*cos(angle) + cos(latitude)*sin(angle)*cos(direction))))
        let nextLon = longitude + atan2(sin(direction)*sin(angle)*cos(latitude), cos(angle)-sin(latitude)*sin(nextLat))
        let degrees = nextLon * 180 / .pi
        let wrapped = (degrees + 540).truncatingRemainder(dividingBy: 360) - 180
        return SelectedCoordinate(latitude: nextLat * 180 / .pi, longitude: wrapped)
    }
}
