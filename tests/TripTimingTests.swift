import Foundation
@main struct TripTimingTests {
 static func main() {
  let now = Date(timeIntervalSince1970: 10000)
  let past = now.addingTimeInterval(-3600), future = now.addingTimeInterval(3600)
  assert(TripTiming.arrival(plannedDeparture: past, confirmedStart: nil, duration: 600, arrivedAt: nil, now: now) == now.addingTimeInterval(600))
  assert(TripTiming.arrival(plannedDeparture: future, confirmedStart: nil, duration: 600, arrivedAt: nil, now: now) == future.addingTimeInterval(600))
  assert(TripTiming.arrival(plannedDeparture: future, confirmedStart: past, duration: 600, arrivedAt: nil, now: now) == past.addingTimeInterval(600))
  assert(TripTiming.arrival(plannedDeparture: future, confirmedStart: nil, duration: 600, arrivedAt: past, now: now) == past, "Arrival must remain fixed after the playback task clears its start time")
  assert(TripTiming.arrival(plannedDeparture: past, confirmedStart: nil, duration: .nan, arrivedAt: nil, now: now) == now)
  print("PASS: future departures, past departures, confirmed starts, completed arrival and invalid durations")
 }
}
