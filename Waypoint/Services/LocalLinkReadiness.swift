import Foundation

/// iOS can report NEVPNStatus.connected before the local interface has an address.
enum LocalLinkReadiness {
    @MainActor static func wait(
        until deadline: ContinuousClock.Instant,
        interval: Duration = .milliseconds(150),
        ready: () -> Bool
    ) async throws -> Bool {
        while true {
            try Task.checkCancellation()
            if ready() { return true }
            let now = ContinuousClock.now
            guard now < deadline else { return false }
            try await Task.sleep(for: min(interval, now.duration(to: deadline)))
        }
    }
}
