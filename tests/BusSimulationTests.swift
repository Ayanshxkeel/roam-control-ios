import Foundation
@main struct BusSimulationTests {
 static func main() {
  for distance in [0.0, -1, .nan, .infinity] { assert(BusSimulationSchedule(distance: distance) == nil) }
  let bus = BusSimulationSchedule(distance: 6000)!
  assert(bus.stops.count == 11)
  assert(abs(bus.duration - (6000 / (28.0 / 3.6) + 15 + 200)) < 0.001)
  assert(bus.sample(at: 0).stop == 0 && bus.sample(at: 14.99).fraction == 0)
  assert(bus.sample(at: 15).speed == 28 && bus.sample(at: 15).stop == nil)
  for stop in bus.stops {
   for elapsed in [stop.arrival, (stop.arrival + stop.departure)/2, stop.departure - 0.001] {
    let sample = bus.sample(at: elapsed)
    assert(sample.stop == stop.id && sample.speed == 0)
    assert(abs(sample.fraction - stop.fraction) < 1e-9)
   }
   let depart = bus.sample(at: stop.departure)
   assert(depart.stop == nil && abs(depart.fraction - stop.fraction) < 1e-9)
  }
  var previous = 0.0
  for elapsed in stride(from: 0.0, through: bus.duration, by: 0.1) {
   let sample = bus.sample(at: elapsed)
   assert(sample.fraction >= previous && (0...1).contains(sample.fraction))
   assert(sample.fraction - previous <= 0.1 / bus.movingDuration + 1e-9, "Stop release must not jump forward")
   previous = sample.fraction
  }
  let arrival = bus.sample(at: bus.duration)
  assert(arrival.fraction == 1 && arrival.speed == 0 && arrival.stop == nil)
  assert(bus.sample(at: bus.duration + 100).fraction == 1)
  assert(bus.sample(at: -100).fraction == 0 && bus.sample(at: .nan).fraction == 0)
  assert(BusSimulationSchedule(distance: 100)!.stops.count == 1)
  assert(BusSimulationSchedule(distance: 1_000_000)!.stops.count == 13)
  print("PASS: fictional bus stop generation, boarding waits, stop holds, continuous departures, exact arrival and bounded schedules")
 }
}
