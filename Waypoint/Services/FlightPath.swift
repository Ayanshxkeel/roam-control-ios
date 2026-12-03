import Foundation
import CoreLocation

/// A simulated great-circle path, not airline routing or a live flight track.
struct FlightPath {
    let origin: CLLocationCoordinate2D
    let destination: CLLocationCoordinate2D
    func position(fraction: Double) -> CLLocationCoordinate2D {
        let t = min(1, max(0, fraction))
        if t == 0 { return origin }
        if t == 1 { return destination }
        func vector(_ p: CLLocationCoordinate2D) -> (Double, Double, Double) {
            let lat = p.latitude * .pi / 180, lon = p.longitude * .pi / 180
            return (cos(lat) * cos(lon), cos(lat) * sin(lon), sin(lat))
        }
        let a = vector(origin), b = vector(destination)
        let angle = acos(min(1, max(-1, a.0*b.0 + a.1*b.1 + a.2*b.2)))
        if angle < 0.000001 { return origin }
        // Choose a deterministic perpendicular arc for antipodal endpoints.
        let v: (Double, Double, Double)
        if abs(sin(angle)) < 0.000001 {
            let ref = abs(a.2) < 0.9 ? (0.0, 0.0, 1.0) : (0.0, 1.0, 0.0)
            let c = (a.1*ref.2 - a.2*ref.1, a.2*ref.0 - a.0*ref.2, a.0*ref.1 - a.1*ref.0)
            let n = sqrt(c.0*c.0 + c.1*c.1 + c.2*c.2)
            v = (cos(.pi*t)*a.0 + sin(.pi*t)*c.0/n, cos(.pi*t)*a.1 + sin(.pi*t)*c.1/n, cos(.pi*t)*a.2 + sin(.pi*t)*c.2/n)
        } else {
            let u = sin((1-t)*angle)/sin(angle), w = sin(t*angle)/sin(angle)
            v = (u*a.0+w*b.0, u*a.1+w*b.1, u*a.2+w*b.2)
        }
        return CLLocationCoordinate2D(latitude: atan2(v.2, hypot(v.0,v.1))*180 / .pi, longitude: atan2(v.1,v.0)*180 / .pi)
    }
}
