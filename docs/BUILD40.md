# Build 40: one main Community map

Removed the Regular map tab, its selection state and the obsolete two-tab view. A single Community map header now appears under search. The main map always supports Community pins when the current account has joined; map styles, location/route tools and the compact joystick/sidebar remain available on that same surface.

The header opens the existing Community access flow when needed and frames shared users when allowed. Updated notices no longer direct users to a removed Regular map. Consent, OS location permissions, approximate-coordinate handling, membership/owner access checks and the ability to leave are unchanged. Nonparticipants are not enrolled automatically and their locations do not become public. Without joining, users can still use their own map/location controls without other people's pins.

Validation: unsigned iPhone Release compilation and account/Community consent regression checks passed. On-device appearance still needs verification. This local installer does not automatically replace the public GitHub release.
