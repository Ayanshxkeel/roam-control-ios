import Foundation

@main struct SimulationStopCoordinatorTests {
    @MainActor static func main() async {
        let coordinator = SimulationStopCoordinator()
        var clearCount = 0
        var resumedCount = 0
        let first = Task { @MainActor in
            await coordinator.run {
                clearCount += 1
                try? await Task.sleep(for: .milliseconds(100))
                assert(!Task.isCancelled, "Cleanup must be independent of caller cancellation")
            }
            resumedCount += 1
        }
        while !coordinator.isRunning { await Task.yield() }
        let second = Task { @MainActor in
            await coordinator.run { assertionFailure("A simultaneous stop must share existing cleanup") }
            resumedCount += 1
        }
        first.cancel(); second.cancel()
        await first.value; await second.value
        assert(clearCount == 1 && resumedCount == 2 && !coordinator.isRunning)
        await coordinator.run { clearCount += 1 }
        assert(clearCount == 2 && !coordinator.isRunning, "A later session must get its own cleanup")
        let joined = Task { @MainActor in
            await coordinator.run {
                clearCount += 1
                try? await Task.sleep(for: .milliseconds(50))
            }
        }
        while !coordinator.isRunning { await Task.yield() }
        assert(coordinator.isRunning, "Pending cleanup must block new session starts")
        await coordinator.run { assertionFailure("Join an in-flight cleanup instead of issuing a second clear") }
        await joined.value
        assert(clearCount == 3 && !coordinator.isRunning)
        print("PASS: coalesced stop requests, cancelled callers, cleanup completion, new-session cleanup and start blocking")
    }
}
