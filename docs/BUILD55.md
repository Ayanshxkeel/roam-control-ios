# Build 55 — optional experimental impact alerts

Published as [Roam Control Beta 7 — Build 55](https://github.com/Ayanshxkeel/roam-control-ios/releases/tag/v2.0.0-beta.7). The unsigned installer must be signed for each user’s own iPhone.

## Behavior

Under Emergency, a user may enable possible-impact alerts for their account on this iPhone. The setting is off by default, isolated between accounts, and does not upload motion samples. Monitoring runs only in the foreground while a simulated location session is active and a valid emergency contact is saved.

The accelerometer is sampled at a requested 50 Hz. After one second of baseline sampling, the experimental rule triggers on a magnitude of at least 6 g with a rise of at least 4 g from the immediately preceding reading within 150 ms. A 60-second cooldown limits repeated warnings. These thresholds are arbitrary engineering heuristics, not validated crash thresholds. Phone drops may trigger them; actual crashes may be missed, and device sensor range varies.

A trigger immediately requests route/playback cancellation and real-GPS restoration. A dedicated foreground alert window displays the existing SOS screen above route, flight and settings presentations, starts a 10-second beep countdown, and offers “I’m okay” to cancel. Restoration does not wait for the countdown and remains best effort. If the countdown completes without cancellation, the app opens the saved contact's iOS telephone confirmation prompt. The user must confirm before dialing. It cannot silently call, determine whether a call connected, or dispatch emergency services.

Closing/backgrounding the app, changing accounts or disabling the setting cancels monitoring and any active impact window. Account identity, current contact and foreground state are rechecked before opening a call prompt. Manual SOS still offers a call button after its countdown rather than opening a prompt automatically.

## Last location

The existing app model saves its own last simulated coordinate. No separate Life360 last-location/history control was added; this app cannot force another app's location-history display.

## Validation and limitations

Unsigned iPhone compilation, all 17 Swift regression programs, the PostgreSQL-backed account suite, whitespace checks and IPA integrity passed. New checks exercise the spike rule, warm-up, cooldown, stale/invalid samples, sample gaps and gradual motion. Emergency preference tests verify per-account persistence/isolation. No real calls were placed.

This is not reliable crash detection or an emergency-response service. No physical-device accelerometer, real crash, alert-window ordering, audio output, GPS restoration or call-prompt behavior was validated. There is no monitoring when locked, backgrounded or closed. Internet/cellular availability, audio routing, sensor limitations and native developer connectivity may prevent useful behavior. Use the phone's supported emergency features for actual emergency protection.


For publication, account actions, route content/playback and map rendering were split into smaller files to pass the existing 400-line source-size check. The iPhone app was rebuilt and regression checks rerun after this organizational change.
