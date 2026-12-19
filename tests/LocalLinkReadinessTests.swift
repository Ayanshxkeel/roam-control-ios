import Foundation

@main struct LocalLinkReadinessTests {
    @MainActor static func main() async throws {
        var polls = 0
        let ready = try await LocalLinkReadiness.wait(
            until: .now.advanced(by: .seconds(1)), interval: .milliseconds(1)
        ) {
            polls += 1
            return polls == 3
        }
        precondition(ready && polls == 3)
        let expired = try await LocalLinkReadiness.wait(until: .now) { false }
        precondition(!expired)
        let connected = try await LocalLinkReadiness.wait(until: .now) { true }
        precondition(connected)
        let operation = Task { @MainActor in
            try await LocalLinkReadiness.wait(until: .now.advanced(by: .seconds(1))) { false }
        }
        operation.cancel()
        do {
            _ = try await operation.value
            preconditionFailure("Cancelled readiness check must stop")
        } catch is CancellationError { }
        print("PASS: immediate link, delayed interface, timeout and cancelled VPN setup")
    }
}
