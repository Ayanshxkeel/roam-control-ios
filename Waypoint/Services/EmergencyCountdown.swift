import Foundation

/// Monotonic time avoids stretching the countdown when the UI is busy or the wall clock changes.
struct EmergencyCountdown {
    let startedAt: TimeInterval
    let duration: Int
    init(now: TimeInterval, duration: Int = EmergencyTone.duration) {
        self.startedAt = now
        self.duration = max(1, duration)
    }
    func remaining(at now: TimeInterval) -> Int {
        guard now.isFinite, startedAt.isFinite else { return duration }
        let seconds = min(Double(duration), max(0, Double(duration) - max(0, now - startedAt)))
        return Int(ceil(seconds))
    }
}
