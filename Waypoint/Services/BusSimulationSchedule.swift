import Foundation

/// Fictional bus timing for a road route. These stops are not transit stops or timetable data.
struct BusSimulationSchedule {
    struct Stop: Identifiable {
        let id: Int
        let fraction: Double
        let arrival: Double
        let departure: Double
    }
    struct Sample { let fraction: Double; let speed: Double; let stop: Int? }
    let movingDuration: Double
    let stops: [Stop]
    let duration: Double
    let speed = 28.0

    init?(distance: Double) {
        guard distance.isFinite, distance > 0 else { return nil }
        let travel = distance / (28.0 / 3.6)
        guard travel.isFinite else { return nil }
        let count = Int(min(12, max(0, floor(distance / 600))))
        movingDuration = travel
        var generated = [Stop(id: 0, fraction: 0, arrival: 0, departure: 15)]
        if count > 0 {
            for index in 1...count {
                let fraction = Double(index) / Double(count + 1)
                let arrival = fraction * travel + 15 + Double(index - 1) * 20
                generated.append(Stop(id: index, fraction: fraction, arrival: arrival, departure: arrival + 20))
            }
        }
        stops = generated
        duration = travel + 15 + Double(count) * 20
    }
    func sample(at elapsed: Double) -> Sample {
        let elapsed = elapsed.isFinite ? max(0, elapsed) : 0
        if elapsed >= duration { return Sample(fraction: 1, speed: 0, stop: nil) }
        if let stop = stops.first(where: { elapsed >= $0.arrival && elapsed < $0.departure }) {
            return Sample(fraction: stop.fraction, speed: 0, stop: stop.id)
        }
        let waiting = stops.filter { $0.departure <= elapsed }.reduce(0.0) { $0 + $1.departure - $1.arrival }
        return Sample(fraction: min(1, max(0, (elapsed - waiting) / movingDuration)), speed: speed, stop: nil)
    }
}
