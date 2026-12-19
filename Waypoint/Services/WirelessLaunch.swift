import Foundation

enum PhysicalConnectionKind: Equatable, Sendable {
    case unknown
    case offline
    case cellular
    case wifi
}

enum WirelessLaunch {
    enum Link: Equatable { case existing, builtIn, external }
    static func link(active: Bool, embedded: Bool) -> Link {
        if active { return .existing }
        return embedded ? .builtIn : .external
    }

    // A new cellular session needs the guided offline start even if an old
    // readiness flag survived a network change. Never replace a live session.
    static func needsGuide(path: PhysicalConnectionKind, live: Bool, ready: Bool, linked: Bool) -> Bool {
        guard !live else { return false }
        return path == .cellular || !ready || !linked
    }
}

/// A route, flight or walking controller must wait until the guide actually
/// finishes. Late callbacks from a cancelled start cannot resume a later trip.
@MainActor final class GuidedSessionWaiter {
    private var pending: (id: UUID, completion: CheckedContinuation<UUID?, Never>)?

    func wait(for id: UUID, onCancel: @escaping @MainActor () -> Void) async -> UUID? {
        guard pending == nil else { return nil }
        return await withTaskCancellationHandler {
            await withCheckedContinuation { completion in
                pending = (id, completion)
            }
        } onCancel: {
            Task { @MainActor in
                if self.pending?.id == id { onCancel() }
            }
        }
    }

    @discardableResult
    func end(_ id: UUID?, session: UUID? = nil) -> Bool {
        guard let pending, pending.id == id else { return false }
        self.pending = nil
        pending.completion.resume(returning: session)
        return true
    }
}
