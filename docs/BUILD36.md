# Build 36: sign-in loading recovery

A user reported the app getting stuck while opening or signing in. Public checks found the account service responding successfully, authenticated endpoints returning the expected 401 without a session, and the public GitHub download still serving Build 30. The exact affected-device failure was not reproduced.

Account traffic now uses a dedicated ephemeral URLSession, with a 15-second idle request timeout, 20-second total resource timeout and connectivity waiting disabled. A stalled request reports a timeout instead of waiting indefinitely for connectivity or a slowly delivered resource. Existing saved-profile/offline behavior remains intact.

The sign-in form now displays Cancel sign-in while authentication is pending. Cancelling releases the loading state and invalidates that authentication attempt. An older cancelled response cannot install a session, clear a successful retry or change its loading state. Timeout messages explicitly advise checking connectivity and retrying. These controls also apply to account creation and owner sign-in.

Regression checks passed for bounded configuration, cancellation/retry races, timeout feedback/spinner cleanup, cached account isolation, consent races, offline relaunch, reconnect and session revocation. Unsigned iPhone Release compilation passed. Includes the Build 35 audit fixes and earlier travel/joystick additions. Physical-device/network reproduction of the reported failure remains pending; no blanket claim that every loading issue is fixed is made.
