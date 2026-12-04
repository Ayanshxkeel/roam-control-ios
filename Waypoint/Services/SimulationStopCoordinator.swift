import Foundation

/// All stop callers await one independent cleanup, even if their playback task is cancelled.
@MainActor final class SimulationStopCoordinator {
    private var task: Task<Void, Never>?
    private var operationID: UUID?
    var isRunning: Bool { task != nil }

    func run(_ cleanup: @escaping @MainActor () async -> Void) async {
        if let task { await task.value; return }
        let id = UUID()
        operationID = id
        let work = Task { @MainActor in await cleanup() }
        task = work
        await work.value
        guard operationID == id else { return }
        task = nil; operationID = nil
    }
}
