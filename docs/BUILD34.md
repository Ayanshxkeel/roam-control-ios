# Build 34: walking joystick

The main map's bottom controls now open a liquid-material Walking joystick panel. Start uses the active simulated position if present, otherwise the selected pin; the coordinates are displayed. The existing private destination check-in is required before a new session starts, using the walking report type. No backend schema change is needed.

Dragging the joystick moves north/east/south/west geographically, independent of camera rotation. Deflection scales movement up to the selected 0.2–6 km/h walking speed. Device updates run at approximately 0.1-second intervals. Each elapsed interval is capped at 0.25 seconds so a stall cannot cause a long catch-up jump. The central dead zone holds position. Half-metre N/E/S/W buttons provide discrete movement, disabled during an active drag or a pending write. This is free movement, not road snapping or route navigation.

Release holds the latest position and restarts the resend heartbeat. Done stops movement and holds the last spoofed point; Stop & Restore requests real GPS restoration. Leaving the foreground resets the direction and holds rather than continuing a drag. Closing during initial connection cancels startup and restores any newly created session. Emergency action cancels movement and uses the existing manual emergency flow. Cleanup checks its session ownership before holding/restoring, preserving newer sessions.

The panel is scrollable for smaller screens and the joystick drag takes precedence over panel scrolling. Coordinates and pace are shown live. The map remains visible behind the panel.

Validation: movement tests passed for half-metre distance, cardinal directions, accumulated walking pace, dateline/poles and invalid inputs. Unsigned iPhone Release compilation passed. On-device dragging, modal interactions, cellular/device connection and GPS restoration still need testing. Third-party map animation/upload timing is not controlled by this feature.
