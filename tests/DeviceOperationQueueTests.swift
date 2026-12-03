import Foundation
final class WorkLog: @unchecked Sendable {
 private let lock = NSLock()
 private var entries: [String] = []
 func append(_ s: String) { lock.lock(); entries.append(s); lock.unlock() }
 var values: [String] { lock.lock(); defer { lock.unlock() }; return entries }
}
@main struct DeviceOperationQueueTests {
 static func main() async throws {
  let queue = DeviceOperationQueue(), log = WorkLog(), started = DispatchSemaphore(value: 0)
  let blocker = Task { try await queue.perform { started.signal(); Thread.sleep(forTimeInterval: 0.15); log.append("existing") } }
  await withCheckedContinuation { continuation in DispatchQueue.global().async { started.wait(); continuation.resume() } }
  let staleWrite = Task { try await queue.perform(cancellationAware: true) { log.append("stale") } }
  try await Task.sleep(for: .milliseconds(20)); staleWrite.cancel()
  let restore = Task { try await queue.perform { log.append("restore") } }
  restore.cancel()
  _ = try await blocker.value
  do { _ = try await staleWrite.value; assertionFailure("Cancelled queued write must not execute") } catch is CancellationError { }
  _ = try await restore.value
  assert(log.values == ["existing", "restore"], "Restoration must remain ordered after in-flight work even when cancelled")
  _ = try await queue.perform(cancellationAware: true) { log.append("current") }
  assert(log.values.last == "current")
  print("PASS: serial ordering, cancelled queued-write suppression and uncancellable restore cleanup")
 }
}
