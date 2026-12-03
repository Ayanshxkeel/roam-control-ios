import Foundation
@main struct TravelPinTests {
 static func main() {
  let modes = ["Walking", "Cycling", "Driving", "Transit", "Flight"]
  for mode in modes {
   guard let symbol = TravelPin.symbol(for: mode) else { fatalError("Missing mode") }
   assert(TravelPin.mode(for: symbol) == mode)
  }
  for symbol in ["circle.fill", "star.fill", "paperplane.fill", "mappin.circle.fill"] {
   assert(TravelPin.mode(for: symbol) == nil, "Decorative pins must not silently change routing")
  }
  assert(TravelPin.mode(for: "bus.fill") == "Transit")
  assert(TravelPin.mode(for: "airplane") == "Flight")
  print("PASS: walking/cycling/driving/transit/flight mapping; decorative pins retain their mode")
 }
}
