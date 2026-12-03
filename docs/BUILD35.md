# Build 35: app and service review

Reviewed December 3, 2026. This build includes the earlier route, flight, travel-icon, joystick and manual emergency work, plus the fixes below. The review combines focused source inspection of the device/session lifecycle, playback, account and sharing flows, native bridge, image/pairing inputs and account service with repository-wide scans, deterministic regressions and iPhone Release compilation. It is not a guarantee that every possible bug has been eliminated.

## Confirmed issues fixed

| Area | Issue and correction |
| --- | --- |
| Account switching | A delayed settings/member/community response could affect state after sign-out or account replacement. Authenticated responses now check a session generation; paginated member/community/history work checks its originating session. Community loads also check consent revision. |
| Cached private data | Successful authentication could briefly retain the previous account's messages or user list. Account transitions now clear messages, members, Community pins, read/dismiss state and sharing state. Failed authentication no longer leaves a usable token in memory. |
| Sign-out | Local sign-out previously waited for network requests. Local state and Keychain persistence now clear first; revocation uses the captured old token independently. Sign-out/account revocation cancels playback, closes pending guided setup and requests restoration. |
| Cancelled starts | A guided native location write could succeed just before task cancellation and then exit without clearing it. That cancellation path now clears the native location. Ordinary starts also verify cancellation/account generation before and after the write. Spoof approvals cannot launch after account state disappears. |
| Device write queue | Cancelled queued movement/resend writes could still execute. The shared serial executor now discards cancelled location writes before native execution, while restore/disconnect/fence operations remain uncancellable. A write already inside the native library cannot be interrupted. Cancelled movement is not falsely classified as a lost connection. |
| Foreground recovery | Returning to the foreground could queue an older coordinate captured before playback advanced. Recovery checks session identity and uses the latest point, avoiding writes during an active update. |
| Driving data | Empty/mismatched/nonfinite profile data could index invalid arrays or create unusable durations. Validation now returns an empty profile safely. Very low speed caps are preserved. Playback uses binary search through cumulative leg times instead of scanning every previous segment on each tick. Invalid route durations now produce an explanation. |
| Notifications | Session cleanup removed all pending app notifications, including departure reminders. It now removes only spoof-watchdog requests. Rapid location updates no longer reschedule a watchdog ten times per second; watchdog refreshes are throttled to five-second intervals. Stale launch watchdogs are cleaned separately. |
| Profile photos | Full-size image decoding could allocate substantial memory for a small avatar. Upload processing and avatar rendering use bounded ImageIO thumbnails with orientation handling and size/pixel limits; invalid images fall back to the placeholder. |
| Pairing import | Nonempty but corrupt/oversized files could overwrite a usable pairing record and appear ready. Import now checks a size-limited XML/binary plist dictionary before replacing the stored file. The native library still validates pairing fields and device identity. |
| Service inputs | Malformed JSON, malformed UUID-shaped strings and nonnumeric offsets could reach parsing/database errors. They now return validation errors. The flight-kind schema upgrade checks whether it is needed instead of rebuilding its constraint on every cold initialization. |
| Compiler checks | Addressed the reviewed main-actor location-delegate conformance warning and explicit closure capture warning. The SDK's informational AppIntents extraction warning remains because this app has no App Intents. |

## Validation

Run `bash scripts/run-regressions.sh` on a Mac with the project test dependencies installed. All eleven Swift regression programs and the PostgreSQL-backed account-service suite passed:

- Saved/offline login, reconnect, revocation, consent races, immediate local sign-out, account-switch cache isolation and delayed settings after sign-out.
- Serial device-work ordering, suppression of cancelled queued writes, uncancellable restoration cleanup, and bounded waits for pending writes from a cancelled playback task.
- Driving input validation, finite duration, speed caps, monotonic travel and arrival.
- Flight endpoints, identical/antipodal coordinates and date-line crossings; half-metre walking movement, accumulated pace, poles and invalid inputs; route-coverage geometry and travel-icon mappings.
- Five-second PCM sound validity, amplitude and duration; bounded image decoding and EXIF orientation; valid XML/binary pairing containers and malformed/oversized input rejection.
- Backend authorization, recipient isolation, messaging, reports, pagination, optional sharing, Community access, deletion, input validation and repeatable migration from the older report constraint.

Unsigned iPhone Release compilation passed. Current tracked and untracked source scans found no plaintext owner passwords. The service changes were deployed; public checks confirmed malformed-input rejection and authenticated-only report access. No real user was messaged, no phone call was placed, and no emergency service was contacted during testing.

## Remaining verification and limits

- Actual device pairing, native developer-service timeouts, cellular handoff, GPS restoration after connection loss, sustained background playback, gesture/modal presentation and audio output need installed-iPhone testing. Native operations already running in the dependency cannot be forcibly interrupted safely. If restoration cannot be confirmed, disconnect LocalDevVPN/restart and verify GPS independently.
- Signing expiry/revocation occurs before app launch and cannot be repaired by app code. Re-sign/refresh or reinstall over the existing app using the same signing account.
- Emergency actions remain manual; there is no validated crash detector, unattended dialing or guaranteed audible alarm. Community location sharing remains opt-in.
- Worldwide in-app transit timetable playback still needs a configured routing provider. Flight movement is a simulated great-circle path, not live airline data. Snapchat/Life360 animations, stored history and upload timing are outside this app's control.
- Email verification/password-reset delivery, background push notifications, large-scale load tests, a penetration test, and physical-device UI automation were not implemented or certified by this review.
- Driving speed-limit previews currently send the previewed route geometry to the public Valhalla routing service. Apple map/search/imagery requests and account-server traffic also require connectivity. Speed limits can be incomplete; missing data uses the documented fallback.

The new installer must be signed and installed to test these changes. Publishing a new GitHub installer is a separate release step; the public Build 30 download is not automatically replaced by this audit.
