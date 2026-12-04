import Foundation
import CoreLocation
@main struct WalkingMovementTests {
 static func main() {
  let start = SelectedCoordinate(latitude: 43.6, longitude: -79.7)
  let north = WalkingMovement.step(from: start, metres: 0.5, bearing: 0)
  let east = WalkingMovement.step(from: start, metres: 0.5, bearing: 90)
  assert(north.latitude > start.latitude && east.longitude > start.longitude)
  let distance = CLLocation(latitude: start.latitude, longitude: start.longitude).distance(from: CLLocation(latitude: north.latitude, longitude: north.longitude))
  assert((0.49...0.51).contains(distance), "Half-metre steps must remain small")
  var walking = start
  for _ in 0..<1000 { walking = WalkingMovement.step(from: walking, metres: (3.0/3.6)*0.1, bearing: 0) }
  let travelled = CLLocation(latitude: start.latitude, longitude: start.longitude).distance(from: CLLocation(latitude: walking.latitude, longitude: walking.longitude))
  assert((82...84).contains(travelled), "3 km/h for 100 seconds should move about 83 metres")
  let crossing = WalkingMovement.step(from: .init(latitude: 0, longitude: 179.999999), metres: 1, bearing: 90)
  assert(crossing.isValid && crossing.longitude < 0)
  for lat in [-90.0, -89.999999, 89.999999, 90.0] {
   for bearing in [0.0, 90, 180, 270] { assert(WalkingMovement.step(from: .init(latitude: lat, longitude: 15), metres: 0.5, bearing: bearing).isValid) }
  }
  assert(WalkingMovement.step(from: start, metres: .nan, bearing: 0) == start)
  assert(WalkingMovement.step(from: start, metres: -1, bearing: 0) == start)
  let held = WalkingMovement.sample(from: start, x: 1, y: 1, radius: 38, speed: 3, elapsed: 0.1)
  assert(held.coordinate == start && held.pace == 0)
  let half = WalkingMovement.sample(from: start, x: 0, y: -19, radius: 38, speed: 6, elapsed: 0.1)
  assert(abs(half.pace - 3) < 0.001 && half.coordinate.latitude > start.latitude)
  let eastSample = WalkingMovement.sample(from: start, x: 38, y: 0, radius: 38, speed: 6, elapsed: 0.1)
  assert(eastSample.coordinate.longitude > start.longitude && abs(eastSample.pace - 6) < 0.001)
  let stalled = WalkingMovement.sample(from: start, x: 38, y: 0, radius: 38, speed: 6, elapsed: 60)
  let displacement = CLLocation(latitude: start.latitude, longitude: start.longitude).distance(from: CLLocation(latitude: stalled.coordinate.latitude, longitude: stalled.coordinate.longitude))
  assert(displacement < 0.43, "A stalled joystick tick must not jump minutes of walking")
  assert(WalkingMovement.sample(from: start, x: .nan, y: 0, radius: 38, speed: 3, elapsed: 0.1).pace == 0)
  print("PASS: half-metre steps, walking pace, cardinal movement, poles, dateline and invalid input")
 }
}
