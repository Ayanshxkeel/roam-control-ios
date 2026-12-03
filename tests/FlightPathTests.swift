import Foundation
import CoreLocation
@main struct FlightPathTests {
 static func main() {
  let a = CLLocationCoordinate2D(latitude: 43.68, longitude: -79.63)
  let b = CLLocationCoordinate2D(latitude: 51.47, longitude: -0.45)
  let p = FlightPath(origin: a, destination: b)
  assert(p.position(fraction: 0).latitude == a.latitude)
  assert(p.position(fraction: 1).longitude == b.longitude)
  for i in 0...100 { assert(CLLocationCoordinate2DIsValid(p.position(fraction: Double(i)/100))) }
  let crossing = FlightPath(origin: .init(latitude: 0, longitude: 179), destination: .init(latitude: 0, longitude: -179))
  assert(abs(crossing.position(fraction: 0.5).longitude) > 179.9)
  let opposite = FlightPath(origin: .init(latitude: 0, longitude: 0), destination: .init(latitude: 0, longitude: 180))
  for i in 0...100 { assert(CLLocationCoordinate2DIsValid(opposite.position(fraction: Double(i)/100))) }
  assert(FlightPath(origin: a, destination: a).position(fraction: 0.5).latitude == a.latitude)
  print("PASS: flight endpoints, finite path, dateline, identical and antipodal coordinates")
 }
}
