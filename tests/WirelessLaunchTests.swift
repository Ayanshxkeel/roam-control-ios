import Foundation

@main struct WirelessLaunchTests {
    @MainActor static func main() async {
        precondition(WirelessLaunch.link(active: true, embedded: true) == .existing)
        precondition(WirelessLaunch.link(active: true, embedded: false) == .existing)
        precondition(WirelessLaunch.link(active: false, embedded: true) == .builtIn)
        precondition(WirelessLaunch.link(active: false, embedded: false) == .external)
        for path in [PhysicalConnectionKind.wifi, .cellular, .offline, .unknown] {
            precondition(!WirelessLaunch.needsGuide(path: path, live: true, ready: true, linked: true))
            precondition(WirelessLaunch.needsGuide(path: path, live: false, ready: false, linked: false))
        }
        precondition(WirelessLaunch.needsGuide(path: .cellular, live: false, ready: true, linked: true))
        precondition(WirelessLaunch.needsGuide(path: .wifi, live: false, ready: true, linked: false))
        precondition(!WirelessLaunch.needsGuide(path: .wifi, live: false, ready: true, linked: true))
        let waiter = GuidedSessionWaiter()
        let first = UUID(), second = UUID(), session = UUID()
        let cancelled = Task { @MainActor in
            await waiter.wait(for: first) { waiter.end(first) }
        }
        cancelled.cancel()
        let abandoned = await cancelled.value
        precondition(abandoned == nil)
        let complete = Task { @MainActor in
            await waiter.wait(for: second) { waiter.end(second) }
        }
        for _ in 0..<100 {
            await Task.yield()
            precondition(!waiter.end(first))
            if waiter.end(second, session: session) { break }
        }
        complete.cancel()
        let active = await complete.value
        precondition(active == session)
        precondition(!waiter.end(second))
        print("PASS: wireless startup, existing link priority, stale callbacks, cancellation and playback handoff")
    }
}
