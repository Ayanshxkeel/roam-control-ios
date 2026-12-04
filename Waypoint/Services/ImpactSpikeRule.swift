import Foundation

/// An unvalidated high-impact heuristic, not a crash classifier.
struct ImpactSpikeRule {
    private var previous: (time: Double, magnitude: Double)?
    private var startedAt: Double?
    private var lastTrigger: Double?
    mutating func resetSampling() { previous = nil; startedAt = nil }
    mutating func sample(x: Double, y: Double, z: Double, time: Double) -> Double? {
        guard x.isFinite, y.isFinite, z.isFinite, time.isFinite, time >= 0 else { return nil }
        let magnitude = hypot(hypot(x, y), z)
        guard magnitude.isFinite else { return nil }
        if let previous, time <= previous.time { return nil }
        if startedAt == nil { startedAt = time }
        defer { previous = (time, magnitude) }
        guard let previous, let startedAt, time - startedAt >= 1,
              time - previous.time <= 0.15,
              magnitude >= 6, magnitude - previous.magnitude >= 4,
              lastTrigger.map({ time - $0 >= 60 }) ?? true else { return nil }
        lastTrigger = time
        return magnitude
    }
}
