# Build 38: follow-up regression review

This follow-up review focused on interaction and startup edge cases after the login/session work. The baseline regression suite passed before changes. Source review identified and corrected these additional issues:

- Road route origin/destination editing and Preview could be used during active playback, disrupting or replacing the route state. Route inputs are now locked while playback runs. Starting a route is disabled while its preview is loading; start handlers enforce the same guard.
- A flight's older path remained startable while a new preview was loading. Starting a new preview now clears the old path, and the start handler checks loading state.
- Flight/joystick startup inferred successful ownership by comparing the current session ID with an earlier ID. Concurrent setup could make that inference incorrect. The model now explicitly returns the session it successfully created, with the original Void API retained for existing callers. Flight, joystick and route startup use that result and check its current identity. Existing route origin-hold adoption remains intentional.
- Rapid joystick half-metre inputs could use stale captured positions or overlap an active write. Nudges are serialized, read the current point when executed and block movement while pending. Obsolete resend requests cannot cancel a newer session's resend loop.
- After route completion, clearing the playback start could make the displayed arrival jump forward into the future. Completed trips now retain their actual arrival date. Scheduled and active ETA calculations share one helper.

## Validation

`bash scripts/run-regressions.sh` passed all twelve Swift regression programs and the PostgreSQL-backed service suite. The new timing tests cover future/past departures, confirmed starts, a completed arrival after playback cleanup and invalid durations. Existing checks cover account persistence/renewal/revocation, cancellation/retry, queue ordering, stop cleanup, route/flight/walking geometry, images, pairing, audio and travel icons. Unsigned iPhone Release compilation and archive integrity checks passed.

No live-user message, phone call or emergency call was made. Backend production behavior is unchanged by Build 38; the Build 37 active-session renewal and explicit invalid-session handling remain included. This build has not automatically replaced the public GitHub installer.

Physical-device testing is still needed for dragging/modal presentation, native pairing, GPS restoration, cellular handoff and sustained/background playback. Compilation and deterministic regressions do not establish that every possible app/device issue is fixed.

## Suggested next priorities

1. A redacted diagnostics export containing the app build, iOS version, failing stage and recent connection errors, without credentials, pairing data or precise coordinates.
2. Signing-refresh reminders so users refresh SideStore before installation expiry.
3. An update-available notice linking to the current verified release.
4. Verified-email password recovery, using a configured email provider rather than storing or displaying passwords.
5. Multi-stop itineraries with an explicit duration at each waypoint, beyond the current single timed stop.

These are proposals only, not added features in this build. Worldwide transit playback remains dependent on a routing provider. Snapchat animation and Life360 history/update timing cannot be guaranteed by these changes.
