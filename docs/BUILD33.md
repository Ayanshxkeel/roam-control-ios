# Build 33: travel icons select route modes

Map controls now include bus and plane symbols. Choosing Walking, Bike or Car opens the road planner in Walking, Cycling or Driving mode respectively. The selected road mode and pin stay synchronized; starting road playback selects the matching icon. Plane opens the simulated-flight planner and starting a flight selects the airplane pin. Bus opens Apple Maps transit directions from the active simulated origin (or current location) to the selected pin. It does not run an invented bus itinerary: in-app timetable playback is still pending a provider account.

Decorative pins (classic, orb, star and paperplane) remain visual choices. Changing travel icons is disabled while road playback is active to avoid silently replacing the trip. Selecting a mode opens a planner; it does not bypass preview, destination disclosure or start confirmation.

This only controls Roam Control's map and routing. There is no Snapchat animation integration, Life360 history-setting endpoint or guaranteed third-party upload timing. A double location write cannot guarantee that Life360 records both points or displays the first as its last location; no feature claiming that behavior is added. Roam Control's 0.1-second location writes are not a promise that another app uploads or displays updates at that interval.

Validation: travel-symbol mapping and decorative-pin regression checks passed; unsigned iPhone Release compilation passed. Mode-picker presentation, third-party behavior and device playback remain to be tested on an installed iPhone. Includes the Build 32 stop, preview and emergency-audio fixes.
