import Foundation

enum WalkingMovement {
    struct Sample { let coordinate: SelectedCoordinate; let pace: Double }
    static func sample(from point: SelectedCoordinate, x: Double, y: Double, radius: Double, speed: Double, elapsed: Double) -> Sample {
        guard point.isValid, x.isFinite, y.isFinite, radius.isFinite, radius > 0, speed.isFinite, elapsed.isFinite else { return Sample(coordinate: point, pace: 0) }
        let strength = min(1, hypot(x, y)/radius)
        guard strength > 0.08, elapsed > 0 else { return Sample(coordinate: point, pace: 0) }
        let pace = min(6, max(0.2, speed)) * strength
        let bearing = atan2(x, -y) * 180 / .pi
        return Sample(coordinate: step(from: point, metres: pace/3.6*min(0.25, elapsed), bearing: bearing), pace: pace)
    }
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
