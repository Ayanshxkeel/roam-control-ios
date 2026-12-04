# Build 46 — fictional bus simulation

Local unsigned iPhone IPA; not published to GitHub releases.

Choose the bus icon or Bus simulation in the route planner, choose origin and destination, preview the route, and start playback. The planner uses automobile road geometry with a preference to avoid highways, selects available alternatives, and generates evenly spaced fictional stops along that path. It does not supply real bus lines, services, transfers, station access, lane restrictions or timetables.

The simulation travels at a fixed 28 km/h, waits 15 seconds at the origin, and waits 20 seconds at each generated intermediate stop (up to 12 intermediate stops). During each wait the spoofed coordinate remains stationary. Scrubbing the preview reflects the generated waits. Remaining distance is based on distance progress rather than elapsed time while waiting. The existing pause, scheduled departure, additional timed stop, return-route, consent check-in and Stop & Restore flows remain available. Bus sessions are classified as driving in destination reports.

The bus icon now opens the in-app planner instead of Apple Maps. A separate explicitly labeled Real transit schedules in Apple Maps button is retained for actual timetable information.

## Validation

All 14 Swift regression programs and the PostgreSQL-backed account suite passed. New bus checks cover stop generation, invalid distances, bounded stop counts, boarding, stationary waits, continuous stop departure, monotonic route progress, and exact arrival. Route interpolation checks cover invalid input, clamped endpoints and distance-based intermediate coordinates. Unsigned iPhone compilation and IPA archive integrity passed. Physical-device route playback and visual layout have not been verified.
