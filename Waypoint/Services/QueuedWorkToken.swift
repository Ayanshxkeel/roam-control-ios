import Foundation

/// Cancellation can discard a queued location write; restoration operations remain uncancellable.
final class QueuedWorkToken: @unchecked Sendable {
    private let lock = NSLock()
    private var cancelled = false
    func cancel() { lock.lock(); cancelled = true; lock.unlock() }
    var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }
}
