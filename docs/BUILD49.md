# Build 49 — notification swipe rendering changes

Local unsigned iPhone IPA, not uploaded to GitHub releases.

The user reports a brief black screen when swiping away notifications. The code had native clear-glass opacity/translation animation, parent-level animated removal and temporary notices inside the map's safe-area inset. These are plausible rendering/relayout causes, but the original visual fault has not been reproduced on hardware.

Changes:

- Move transient community notices and spoof-status notifications into an overlay rather than the persistent search/tab inset. Removing a notice no longer changes the map's available layout region.
- Apply the same swipe wrapper to message arrivals, community notices, simulation events and active-location status.
- Animate only upward translation. Remove the whole-banner opacity fade and disable layout animation for the final dismissal callback.
- Measure each banner's height to move long notices completely out of view, rather than assuming every notice fits inside a fixed 180-point exit offset.
- Use a stable ultra-thin translucent material for moving notices rather than native clear-glass morph/fade rendering. Other glass controls remain unchanged.
- Remove the full-screen native-glass wrapper underneath the main MapKit screen. Glass sheet screens are retained.
- Preserve reduced-motion handling, accessibility dismissal, unread message counts, and cancellation when a notice disappears.

Validation: unsigned iPhone compilation, swipe/flick threshold and direction tests, measured-height exit tests, whitespace checks and IPA integrity passed. Tests do not reproduce the graphics compositor. No simulator devices/runtimes were available, so physical-device visual confirmation remains required.
