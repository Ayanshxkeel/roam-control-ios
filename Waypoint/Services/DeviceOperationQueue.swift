import Foundation

/// Native device handles are accessed serially. Never cancel an already-running native call.
final class DeviceOperationQueue: @unchecked Sendable {
    private let queue = DispatchQueue(label: "app.waypoint.device-bridge", qos: .userInitiated)
    func perform<T: Sendable>(cancellationAware: Bool = false, _ operation: @escaping @Sendable () throws -> T) async throws -> T {
        let token = QueuedWorkToken()
        return try await withTaskCancellationHandler {
            if cancellationAware { try Task.checkCancellation() }
            return try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    guard !cancellationAware || !token.isCancelled else {
                        continuation.resume(throwing: CancellationError()); return
                    }
                    continuation.resume(with: Result(catching: operation))
                }
            }
        } onCancel: { token.cancel() }
    }
}
