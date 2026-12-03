import Foundation
@main struct SimulationStopGateTests {
 @MainActor static func main() async {
  var writing = true
  Task { @MainActor in try? await Task.sleep(for: .milliseconds(80)); writing = false }
  let cleanup = Task { @MainActor in await SimulationStopGate.waitUntilIdle { writing } }
  cleanup.cancel()
  let ready = await cleanup.value
  assert(ready && !writing, "Cancelled playback cleanup must wait for a pending write")
  let started = ContinuousClock.now
  let timedOut = await SimulationStopGate.waitUntilIdle(timeout: .milliseconds(60)) { true }
  assert(!timedOut && ContinuousClock.now - started >= .milliseconds(60))
  let idle = await SimulationStopGate.waitUntilIdle { false }
  assert(idle)
  print("PASS: stop waits for pending writes, survives cancellation, and bounds stalled-device waits")
 }
}
