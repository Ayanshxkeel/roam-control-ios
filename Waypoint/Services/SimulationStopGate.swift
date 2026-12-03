import Foundation

/// Cleanup must wait for an in-flight write even when its playback task was cancelled.
enum SimulationStopGate {
    @MainActor static func waitUntilIdle(timeout: Duration = .seconds(3), isBusy: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: timeout)
        while isBusy() {
            guard ContinuousClock.now < deadline else { return false }
            // An independent wait avoids a cancelled playback task spinning on Task.sleep.
            await Task.detached { try? await Task.sleep(for: .milliseconds(20)) }.value
        }
        return true
    }
}
