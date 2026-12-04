# Build 47 — further code review fixes

Local unsigned iPhone build, not uploaded to GitHub releases.

- Recheck the signed-in account, sharing consent, foreground state and absence of a spoof immediately before a queued device-location upload starts. An account switch or privacy change now invalidates that queued upload.
- Reject pairing files whose normalized XML exceeds 2 MB before replacing the stored record. Binary-to-XML conversion can otherwise expand an accepted binary input beyond the next connection's size limit. Added oversized conversion and Unicode/certificate-data round-trip regression checks.
- Change the 10-second manual SOS audio to distinct beeps with silent intervals. Audio remains subject to the phone's output and volume settings, and does not trigger an automatic call.
- Compare suspension completion to the specific deadline rather than an expired boolean, avoiding a brief unlocked state when the deadline is extended.
- Reduce expanded route-panel height in compact vertical layouts while retaining the existing compact glass UI and accessibility sizing.

Required per-account, per-iPhone emergency-contact setup, manual SOS with “I’m okay”, and generated fictional bus routes remain included. Owner location sharing is optional. Automatic crash detection, automatic emergency dispatch and automatic dialing are not implemented.

## Validation

Unsigned iPhone compilation, all 14 Swift regression programs, the PostgreSQL-backed backend account test suite, whitespace checks, and IPA archive integrity passed. The build reports only the SDK's skipped AppIntents metadata extraction warning. Hardware GPS restoration, call prompts, audio routing/volume and visual/gesture behavior still need physical-device testing. No real emergency calls were made. Passing tests does not establish that the app has no remaining bugs.
