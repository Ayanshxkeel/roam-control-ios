import MapKit
@main struct DrivingProfileTests {
 static func main() {
  let a = MKMapPoint(CLLocationCoordinate2D(latitude: 43.6, longitude: -79.7))
  let b = MKMapPoint(CLLocationCoordinate2D(latitude: 43.61, longitude: -79.7))
  for profile in [DrivingProfile(points: [], caps: [], offset: 0), DrivingProfile(points: [a], caps: [], offset: 0), DrivingProfile(points: [a,b], caps: [], offset: 0), DrivingProfile(points: [a,b], caps: [.nan], offset: 0)] {
   assert(profile.duration == 0 && profile.position(at: 1) == nil)
  }
  let p = DrivingProfile(points: [a,b], caps: [40/3.6], offset: 0)
  assert(p.duration.isFinite && p.duration > 0)
  assert(p.position(at: .nan) == nil)
  var previous = -Double.infinity
  for i in 0...1000 {
   let sample = p.position(at: p.duration*Double(i)/1000)!
   assert(CLLocationCoordinate2DIsValid(sample.0) && sample.1 >= 0 && sample.1 <= 40.0001)
   assert(sample.0.latitude >= previous - 1e-10)
   previous = sample.0.latitude
  }
  assert(abs(p.position(at: p.duration)!.0.latitude - b.coordinate.latitude) < 1e-8)
  let slow = DrivingProfile(points: [a,b], caps: [0.2], offset: 0)
  for i in 0..<100 { assert(slow.position(at: slow.duration*Double(i)/100)!.1 <= 0.720001) }
  print("PASS: malformed profiles, finite duration, speed caps, monotonic position, exact arrival and low-speed caps")
 }
}
