# Build 37: retain login and renew active sessions

A report described a recurring sign-in prompt and trouble signing back in. Source inspection found fixed 30-day server sessions, not a seven-day account timer. The particular user's seven-day failure was not reproduced, so this update does not claim to establish that cause.

Valid active sessions now renew to 30 days when used within seven days of expiry. Expired/revoked sessions cannot renew; password sign-in after session expiry remains supported for an existing account. Explicit sign-out is processed even if the session's normal request budget was exhausted, so it can still revoke its token.

Authentication errors now carry explicit SESSION_REQUIRED or SESSION_INVALID codes. The client only removes saved login after those confirmed invalid-session errors, rather than interpreting every gateway/temporary HTTP 401/403 as account revocation. Offline/server failures retain the existing cached profile. The sign-in page distinguishes Roam Control credentials from the installation Apple Account. Stay logged in remains enabled by default; disabling it intentionally avoids persistent login.

Backend tests passed for use beyond a week, near-expiry renewal, expired-token rejection, password sign-in after expiry, account deletion and sign-out. Client tests passed for keeping cached login through unrecognized access errors, confirmed revocation, offline relaunch, consent/session races, cancellation, timeout and retry. iPhone compilation passed; affected-device reproduction is still needed.

Apple's seven-day app-signing expiry, changing signing identities/bundle identifiers, deleting app data, and extended inactivity remain separate reasons to refresh/re-sign or authenticate again. No owner action, account deletion or explicit sign-out is bypassed.
