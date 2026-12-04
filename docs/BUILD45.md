# Build 45 — contact setup and emergency-flow review

Local unsigned iPhone build; not uploaded to GitHub releases.

- New and existing signed-in accounts must save a name and validated contact number on this iPhone before accessing the map. Contact records are isolated by account, persist across relaunches, and are not sent to the owner. Existing global contact settings are intentionally not inherited by another account.
- Manual SOS immediately starts a 10-second sound/countdown while requesting real-GPS restoration independently. “I’m okay” cancels the alert and does not resume spoofing. The countdown uses monotonic elapsed time instead of ten sequential sleeps.
- When the countdown ends, a call button is offered. It never silently dials. Leaving the foreground cancels the countdown and reports that no call was made. GPS restoration remains best effort.
- This build does not implement automatic crash detection or automatic calling. Use Apple Emergency SOS and supported Crash Detection for emergency protection. Real hardware, call handling and audible output have not been verified.
- Mandatory owner location tracking was not added. Existing location-sharing consent remains unchanged.
- The compact glass layout from Build 44 is retained. Removed a per-second TimelineView around the main map; suspension countdown updates are now isolated. Added supported iPad orientations to address the build warning.

## Checks

All 13 Swift regression programs and the PostgreSQL-backed account test suite passed. Added checks for contact validation, cross-account isolation, persisted setup, invalid edit preservation and countdown boundaries. The 10-second sound waveform has validated headers, duration and sample amplitude. Final unsigned iPhone compilation and IPA archive integrity passed.

Physical-phone GPS, gesture layout, audio volume/output, locked/background behavior and call confirmation still need device testing. No real emergency calls were made. Tests cannot establish that every app bug has been found.
