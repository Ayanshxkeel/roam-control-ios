# Build 48 — Regular and Community map tabs restored

Local unsigned iPhone IPA, not uploaded to GitHub releases.

Compact glass tabs below search switch between Regular map and Community map. Regular is the initial view. Both modes retain the same route planner, flight, joystick, pin styles and map controls; the map view is not replaced by a separate screen when switching tabs.

Community mode displays approximate shared pins and swipe-dismissable community status notices for eligible members and owners. New members receive the existing sharing-consent screen. Declining without existing access returns to Regular map. Owner access and last-known retention follow the existing disclosed account rules. Switching to Regular hides other people's pins; it does not disable sharing. Leaving Community map in the profile stops community sharing.

Community polling and automatic framing are restricted to Community mode with valid access. Hidden community pins no longer intercept Regular-map taps. Switching back to Regular clears the selected community-member card.

## Validation

Unsigned iPhone compilation, account/consent/offline regression tests, whitespace checks and IPA archive integrity passed. The account test initially lacked permission to save its temporary Keychain login record; rerunning with Keychain access passed. Map gestures and visual layout have not been tested on a physical phone. No backend change was needed.
