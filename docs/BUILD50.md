# Build 50 — simulation cleanup and interrupted banner fixes

Local unsigned iPhone IPA; not uploaded to GitHub releases.

## Code review fixes

- Coalesce simultaneous Stop & Restore requests so callers await one independent cleanup operation, including when the playback caller was cancelled. Block direct and guided simulation starts while cleanup remains pending.
- Recheck the session, simulation generation and pending stop after an awaited route-location write. Do not accept a late native write as a live route update after stopping was requested. When a stalled route write returns after a bounded stop wait timed out, request restoration again for its original session instead of resuming playback.
- Cancel held-location resends at the beginning of the shared stop operation and prevent new resends while cleanup is pending.
- Reset notification swipe state when a banner reappears after being covered or interrupted, so cancelled dismissal work cannot leave it shifted offscreen and untappable.
- Create the one-shot location deadline before checking authorization, allowing an immediate permission denial to cancel that deadline rather than leaving an orphan timeout task.

## Validation

Unsigned iPhone compilation, all 16 Swift regression programs, the PostgreSQL-backed account test suite, whitespace checks and IPA integrity passed. Added coordinator tests for simultaneous stop calls, cancelled callers, single cleanup execution, subsequent-session cleanup and start blocking. Existing native-queue tests cover serial writes and uncancellable restoration ordering.

The tests do not execute the native device library against a connected iPhone. Physical GPS restoration, stalled-connection recovery, notification compositor behavior and actual gestures remain unverified on a device. No simulator runtime is available. Passing tests is not a guarantee that every remaining bug has been found.
