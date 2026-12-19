# Roam Control

[**Download Roam Control**](https://ayanshxkeel.github.io/roam-control-ios/) · [Connection guide](docs/CONNECTION.md) · [All beta files](https://github.com/Ayanshxkeel/roam-control-ios/releases)

Test location-based experiences on a device you own or have permission to use. Open [Route studio](https://ayanshxkeel.github.io/roam-control-ios/#app) to draw and play routes or download the native app.

| Beta | Download | Setup |
| --- | --- | --- |
| Samsung and Android 10+ | [Signed APK](https://github.com/Ayanshxkeel/roam-control-ios/releases/download/android-v1.0.1/Roam-Control-Android.apk) | Select Roam Control as the mock location app. Includes search, pins and joystick walking. |
| iPhone, Build 58 | [Standard IPA](https://github.com/Ayanshxkeel/roam-control-ios/releases/download/v2.0.0-beta.10/Roam-Control-Build58.ipa) | Sign on your computer or with SideStore. Needs a compatible external local VPN. |
| iPhone, Build 58 with local VPN | [Experimental IPA](https://github.com/Ayanshxkeel/roam-control-ios/releases/download/v2.0.0-beta.10/Roam-Control-Build58-VPN.ipa) | Requires [Apple provisioning for Packet Tunnel on both targets](docs/LOCAL_TUNNEL.md). |

**Registered iPhone testers** can use a [private signed installer with the VPN built in](docs/PRIVATE_INSTALL.md) once their developer team has signed the app and VPN for their device. That flow does not use iloader, SideStore or LocalDevVPN.

Both public iPhone files are unsigned. Chrome can download the files. Apple signing, Developer Mode and a pairing file are still required for iPhone simulation. The browser preview only moves the on-screen marker.

For the browser version on iPhone, open [Roam Web](https://ayanshxkeel.github.io/roam-control-ios/#app) in Chrome. Choose **Share → Add to Home Screen**. No cable or weekly renewal is needed for that version. The [wireless connection guide](docs/CONNECTION.md#using-build-58-with-the-cable-unplugged) covers Wi-Fi and mobile data for the native app.

## Download and run the standard edition on your iPhone

Allow time for the first setup. You will need your iPhone, a compatible computer, a USB cable, an Apple Account, and internet access. These instructions cover the standard iPhone beta. Installation and background behavior can vary by device and iOS version.

### 1. Download the app file

On your computer, open the [Roam Control release page](https://github.com/Ayanshxkeel/roam-control-ios/releases/tag/v2.0.0-beta.10).

1. Scroll to **Assets** and expand it.
2. Download **Roam-Control-Build58.ipa**.
3. Keep it in Downloads so you can find it in the installer.

The Source code ZIP and TAR files are for developers. Choose the **.ipa** file to install the app.

### Download and open iloader on Windows

You can install Roam Control on an iPhone using a Windows laptop; no Mac is needed for installation. Roam Control runs on the iPhone, while iloader on Windows signs and installs it. Use the same **Roam-Control-Build58.ipa** linked above. The Windows-to-iPhone process follows the official tools’ supported setup; it has not yet been tested end to end by this project on Windows hardware.

1. Use a supported 64-bit Windows computer. The [official Windows prerequisites](https://docs.sidestore.io/docs/installation/prerequisites.html) exclude 32-bit Windows and Windows 10 on ARM. Roam Control itself requires iOS 17.4 or later.
2. Install iTunes using the Apple download link in those prerequisites. It supplies Apple’s device-connection software. If your iPhone is not detected, the guide also suggests Apple Devices as an alternative.
3. Download the [official iloader Windows installer (.msi)](https://github.com/nab138/iloader/releases/latest/download/iloader-windows-x64.msi). The [official release page](https://github.com/nab138/iloader/releases/latest) also offers an EXE; choose one installer, not both. Do not download the Mac DMG or source-code ZIP.
4. Open **File Explorer → Downloads**, double-click **iloader-windows-x64.msi**, and finish the installer. Open **iloader** from the Start menu.
5. Connect your iPhone with a USB cable that supports data, unlock it, and approve **Trust This Computer** on the phone. Enter the phone’s passcode if requested.
6. Confirm iloader lists your iPhone. Sign in to your Apple Account inside iloader and enter verification codes there when prompted. This is separate from your Roam Control account.
7. Select your iPhone and choose **Install SideStore (Stable)**. Continue with **2. Install SideStore and prepare this iPhone** below to complete trust, Developer Mode, LocalDevVPN, SideStore sign-in and its first refresh.
8. Return to iloader, select the same phone, click **Import IPA**, and choose **Roam-Control-Build58.ipa** from Downloads. Wait for installation to finish.
9. Open Roam Control on the iPhone, sign up or sign in, and follow **5. Connect LocalDevVPN** and **6. Import this iPhone’s pairing record** below. **Import with SideStore** transfers the record on the phone; you do not need AirDrop or a Mac-generated file.
10. Complete the fixed-pin and **Stop & Restore** test below before starting a moving route. Submit the destination check-in while internet is available, before any airplane-mode handoff prompts.

Keep Wi-Fi and LocalDevVPN connected when installing or refreshing apps in SideStore. Refresh before the displayed signing expiry; free-account signing generally lasts seven days. The laptop is not the route-playback controller: after setup, movement is controlled on the iPhone. Reconnect a computer if reinstalling or repairing pairing is necessary.

#### Windows troubleshooting

| Problem | What to do |
| --- | --- |
| iloader does not list the phone | Unlock the phone, reconnect it, approve Trust, try another data-capable cable/USB port, and confirm iTunes or Apple Devices recognizes it. Complete Apple’s driver installation before retrying iloader. |
| Downloaded a DMG | That is the Mac installer. Download the Windows MSI linked above. |
| IPA will not open on Windows | Open iloader and use **Import IPA**. The IPA is installed onto the iPhone, not run on Windows. |
| Apple Account sign-in fails | Check the exact error against [iloader’s official support resources](https://github.com/nab138/iloader). A server/authentication error does not necessarily mean the password is wrong. Never post passwords, verification codes or pairing files. |
| Pairing is missing or invalid | Finish SideStore’s setup and refresh, then use **Import with SideStore** in Roam Control. Pairing must belong to this exact iPhone; resets or updates can require a replacement. |

### Download and open iloader on your Mac

1. Click the [official iloader Mac installer download](https://github.com/nab138/iloader/releases/latest/download/iloader-darwin-universal.dmg).
2. If your browser asks permission to download, click **Allow**.
3. Wait for the download to finish, then open **Finder → Downloads**.
4. Double-click **iloader-darwin-universal.dmg**.
5. Drag **iloader** into **Applications**. If the installer window has no Applications shortcut, drag the app onto **Applications** in Finder’s sidebar.
6. Open **Finder → Applications** and double-click **iloader**.
7. If macOS asks whether to open the downloaded app, click **Open**. If a different security message appears, check the [official iloader instructions](https://github.com/nab138/iloader#readme).
8. If iloader offers an update, install it and reopen iloader.

For Linux, select the appropriate installer from the [official iloader releases page](https://github.com/nab138/iloader/releases).

### 2. Install SideStore and prepare this iPhone

For a first-time user, SideStore provides a way to install and refresh the app and to supply its pairing record.

1. Follow the [official SideStore prerequisites](https://docs.sidestore.io/docs/installation/prerequisites.html) for your computer.
2. Download iloader from the official link in that guide and open it.
3. Connect your iPhone by USB, unlock it, and approve **Trust This Computer** if prompted.
4. Follow the [SideStore installation guide](https://docs.sidestore.io/docs/installation/install.html), including its Apple Account, trust, pairing, VPN, and first refresh steps.
5. Confirm SideStore opens and refreshes successfully before continuing.

Enter your password and verification codes directly into the installer or SideStore when requested. Each user needs a pairing record created for their own iPhone.

If you already have SideStore working on this iPhone, you can skip to the next step.

### 3. Install Roam Control

Using iloader on your computer:

1. Keep the iPhone connected and unlocked.
2. Select your iPhone in iloader.
3. Click **Import IPA**.
4. Choose **Roam-Control-Build58.ipa** from Downloads.
5. Follow the signing and installation prompts.
6. Wait for iloader to report success.
7. Find **Roam Control** in the iPhone’s App Library.

Alternatively, if SideStore is already configured, transfer the IPA to the iPhone’s Files app, open SideStore, and use its import/install control to select the IPA.

### 4. Enable Developer Mode and trust the installation

1. On the iPhone, open **Settings → Privacy & Security → Developer Mode**.
2. Turn it on if it is off.
3. Restart if prompted, unlock the phone, and confirm **Turn On**.
4. If iOS reports an untrusted developer, open **Settings → General → VPN & Device Management**, select the developer entry for your signing account, and complete the trust prompt.
5. Open Roam Control again.

If Developer Mode is absent, complete the developer-app installation and check the official SideStore troubleshooting instructions before continuing.

### Sign up or sign in to Roam Control

The account-enabled beta requires internet access to sign in and check account status.

1. Open Roam Control after trusting the installation.
2. Select **Sign up** and enter a username, email, and a password of at least eight characters. Choose how you heard about the app and enter the requested social handle.
3. Read the account and follow-policy notice before creating an account. Registration is immediate; this version does not verify email ownership or provide email password reset.
4. Enable **Stay logged in** if you want the app to remember your session securely on this iPhone.
5. For an existing account, select **Sign in**. Use your Roam Control credentials here, not the Apple Account used to install the IPA.
6. Save an emergency-contact name and number when prompted. This is required for new and existing accounts on each iPhone; the contact stays on that phone and is not sent to the owner. You can change it later under **SOS / Emergency**.
7. The profile button is on the right side beneath the map controls. Its red number shows unread messages. Open **Inbox** to read them. Swiping away a message alert keeps the unread count. Messages arrive while the app is open/online or when reopened, not as lock-screen push notifications.

The owner can view registered usernames, emails and submitted social handles, send private inbox messages, and permanently delete accounts across devices. Passwords are not visible to the owner. TikTok follows are not automatically checked. Owner sign-in is reserved for the builder; regular users leave that switch off.

Then continue with LocalDevVPN and pairing below. Online accounts do not replace the device setup required for location simulation. See [account system details](docs/ACCOUNTS.md) for session limits and deletion behavior.

### 5. Connect LocalDevVPN

1. Connect a compatible local VPN. The [LocalDevVPN developer](https://github.com/jkcoxson/LocalDevVPN#download) reports that Apple removed the app from the store. Previous users can check App Store purchases. If you cannot obtain a local VPN, review the requirements for the experimental built-in edition before installing.
2. Open it, choose **Connect**, and approve the VPN configuration prompt.
3. Keep it connected.
4. Use Wi-Fi for the first setup and fixed-pin test.

Roam Control uses this local connection to reach the iPhone’s developer service.

### 6. Import this iPhone’s pairing record

1. Open Roam Control and tap the setup/settings icon.
2. Choose **Import with SideStore**.
3. Approve opening SideStore and returning to Roam Control if prompted.
4. Wait for the import to finish.

If you already have a compatible remote-pairing file for this exact iPhone in Files, use **Choose Pairing File** instead. A pairing file contains private device credentials. Keep it out of screenshots, public repositories, and support reports.

The setup screen shows **Pairing Record**, **Local VPN**, and **Developer Support**. Follow any preparation prompts and wait until the device is ready.

### 7. Try a fixed location first

1. Search for a place or drop a pin on the map.
2. Tap **Start location** and submit the destination check-in while online. It explains that your entered actual destination is shared privately with the owner; Cancel does not start the spoof.
3. Wait for the active simulation status.
4. Check the location in Apple Maps on the same iPhone.
5. Return to Roam Control and tap **Stop & Restore**.
6. Confirm the phone reports its real location again.

If the fixed pin fails, resolve setup before starting a moving route.

### 8. Start a moving route

1. Start a fixed pin at your desired origin if you want the trip to begin there.
2. Select the destination on the main map.
3. Tap **Route**. The active simulated location is the default origin, and the selected pin is the destination.
4. Choose **Driving**, **Walking**, **Cycling**, or **Bus simulation**. Bus simulation uses a road route with fictional stops and waits, not real transit services or timetables.
5. Set the departure time and review the speed settings.
6. Tap **Preview route** and inspect the route on the map.
7. Tap the matching **Start** button, then submit the destination check-in while online.
8. For a future departure, choose **Keep my real location** or **Hold the route origin**.
9. Use **Pause / Resume** during playback or **Stop & Restore** to end it.

For driving, **Speed** is an offset above the road baseline. A +0 offset follows the baseline; +10 adds 10 km/h. Missing limits use 40 km/h. Pace changes for acceleration, braking, and turns. The app does not use live traffic-light states.

Verify behavior on your own device before relying on long departures or locked-screen playback. Another app may display a delayed or cached location.

### Updates and signing refresh

Install a newer IPA over the existing app using the same signing account to retain app data where possible. Free-account signing generally requires refreshing within seven days. Follow your installer’s expiry indicator and refresh instructions.

### If something goes wrong

| Problem | What to check |
| --- | --- |
| IPA downloaded but app missing | Finish signing and installation in iloader or SideStore. Downloading alone does not install an iPhone app. |
| App will not open | Check developer trust, Developer Mode, and signing expiry. |
| Pairing import fails | Use a current remote-pairing record for this exact iPhone and confirm SideStore works. |
| InvalidUtf8AsciiStream or another pairing parsing error | Update to Build 55, which normalizes saved/imported pairing files to XML. If it persists, replace the pairing record with a fresh record for this exact iPhone. Do not upload the pairing file. |
| Start location or route fails | Check LocalDevVPN, the setup status, and a fixed pin first. |
| Another app shows an old pin | Allow it time to refresh. Confirm the current location in Apple Maps on the same phone. |
| Real location does not return | Use Stop & Restore. If restoration cannot be confirmed, disconnect LocalDevVPN or restart the phone, then check again. |

Report your iOS version, installation method, connection type, and exact error in [GitHub Issues](https://github.com/Ayanshxkeel/roam-control-ios/issues).

## Accounts and owner controls

The iPhone app includes shared accounts hosted on Vercel and Neon, saved login, profile photos and a separate inbox. New individual and broadcast messages show a swipe-dismissable in-app alert and a red numbered profile badge. Opening the profile does not mark messages read; opening the inbox does.

The owner dashboard lists users, shows recent activity, manages accounts and Community eligibility, sends individual messages and warnings, applies timed account suspensions with an expiry countdown, and broadcasts **Send notif** messages to current users. Live service tests confirmed delivery to a disposable recipient across independent sign-in sessions. Passwords and database secrets are not included in the repository or IPA.

Before starting or moving a fixed spoof or starting a route, a destination check-in asks where you will actually be going. The form clearly explains that this text is sent privately to the owner and saved in your account’s report history. You can cancel without starting the spoof; submission requires internet. The owner receives an in-app inbox alert and can view reports from each user’s profile. Reports are user-entered and unverified, never public Community pins, and are not an emergency-response service. See [Build 30 details](docs/BUILD30.md).

## Community map and map controls

- **Regular / Community** are tabs under search. The active view is highlighted. Both use the same map and preserve route/spoofing controls.
- Regular map is the initial view. Seeing Community users requires separate opt-in. Switching tabs does not change your sharing consent. Shared public pins use approximate areas, profile photos and usernames. Leaving stops community sharing; private sharing with the owner is separate.
- The owner can see longer-lived last-known approximate community pins only after the user accepts the updated disclosure. Offline pins are labeled as last known, not live GPS.
- Search, satellite/hybrid styles, smaller glowing pins, 2D/3D controls and recenter are supported. Map appearance, route planning and profile controls are on the right beneath recenter. Recenter uses the active spoof first, otherwise a device-reported location with permission.
- Route previews use a compact/collapsible panel; routes are yellow with covered segments green. Look Around uses available Apple street imagery and may differ from the exact selected coordinates.

**Validation:** Build 55 unsigned iPhone compilation, all 17 Swift regression programs and the PostgreSQL-backed account suite passed. Earlier live disposable-account tests checked message delivery and map reports. New sensor alerts, call prompts, physical GPS behavior, gestures and visual contrast remain unverified on an installed iPhone. This is a prerelease.

[Account architecture, deployment and tests](docs/ACCOUNTS.md)

## Who it’s for

- **iOS developers** testing map pins, location-dependent screens, and changes in position.
- **QA testers** reproducing a trip, checking how an app handles a pause, or testing what happens when a session is interrupted.
- **Students and hobbyists** exploring route planning and location simulation on their own iPhones.

## What you can do

- **Test a fixed location.** Search for an address or drop a pin, hold that position, and use **Stop & Restore** to end the simulation.
- **Plan a walking, cycling, or driving trip.** Preview the route on the map, compare alternatives when available, and scrub through the trip before starting.
- **Simulate bus travel inside the app.** Choose a road-route alternative with generated boarding waits and intermediate stops. It is fictional, not a real bus timetable. A separate button opens Apple Maps for actual transit information.
- **Move with a walking joystick or simulate a flight.** Use small walking steps or a great-circle flight preview. These do not control Snapchat Bitmoji animations or Life360 location history.
- **Schedule a departure.** Choose whether the phone should report its real location or hold the route origin while waiting. The planner includes a countdown and optional reminder.
- **Inspect driving pace.** The speed profile uses road limits where available, with a 40 km/h fallback for missing data. It models acceleration and braking for sharper turns and shows the estimated pace and arrival during playback.
- **Control and repeat a trip.** Pause, resume, add a timed stop, or retrace a completed route. Save a favorite pin, reuse recent trip settings, or prepare a new route from the last saved point after an interruption.

For example, a tester can preview a downtown drive, add a two-minute stop, and check how their map responds when movement resumes. They can repeat the same trip from **Recent routes**.

## Emergency contact and experimental impact alert

An emergency-contact name and number are required after sign-in on each iPhone, including after updating an existing account. The contact is stored locally for that account, not sent to the owner.

**Manual SOS** requests real-GPS restoration and starts a 10-second beep warning. **I’m okay** cancels the warning without restarting spoofing. When the manual countdown finishes, a call button is offered.

**Optional experimental impact alerts** are off by default. To enable them, open **SOS / Emergency → Enable possible-impact alerts** and read the disclosure. While Roam Control is open in the foreground and actively spoofing, a strong accelerometer spike can request restoration and show a 10-second warning above the current screen. If it is not cancelled, the saved contact's iOS call-confirmation prompt opens. You must confirm to dial; the app cannot silently place a call or confirm that one connected.

**This is not reliable crash detection or an emergency-response service.** Phone drops can trigger the unvalidated rule; actual crashes may be missed. Monitoring stops when the app is locked, backgrounded or closed. Sound depends on volume/audio output, restoration can fail, and placing a call needs phone service. Sensor readings stay on the device. No real emergency calls or crash tests were performed. Use the phone's supported emergency features for actual emergency protection. See [Build 55 details](docs/BUILD55.md).

## What you need

The public beta is an unsigned iPhone IPA. Installation requires a signing tool such as iloader or SideStore, Developer Mode, LocalDevVPN, and a pairing record for your own iPhone. Follow the [guided setup](docs/SETUP.md), then verify a fixed pin and **Stop & Restore** before trying a route.

Compatibility and background behavior can vary by iOS version and device. Scheduled departures while the phone is locked are unverified. Speed limits can be incomplete, and the driving profile does not use live traffic signal states.


## If “Roam Control is no longer available” appears

This is an iOS launch/signing error, commonly an expired free-account provisioning profile or a revoked certificate; the screenshot alone cannot identify which. It occurs before Roam Control or its account service runs. A free signing period generally lasts seven days. App code cannot extend it.

1. Keep the app installed to preserve local data.
2. On Wi-Fi, connect LocalDevVPN, open SideStore → My Apps, and refresh Roam Control if it is listed. Confirm the new expiry and try again.
3. If SideStore is also expired or Roam Control is not listed, connect and unlock this iPhone on a computer, open iloader, and reinstall SideStore if needed. Use Import IPA to install the current Roam Control IPA over the existing app with the same Apple Account. Follow the [official recovery instructions](https://docs.sidestore.io/docs/troubleshooting).
4. Recheck Settings → General → VPN & Device Management trust and Developer Mode. Never share a signed IPA or pairing record between different users; each person signs the public unsigned download for their own device.
5. If it still fails, report iOS version, installer version and the exact installation error. “Not working” alone cannot distinguish signing, pairing, VPN, account or route failures. Do not publish passwords, verification codes or pairing files.

Enable SideStore background refresh where supported, but check the expiry yourself; background refresh is not guaranteed. See the [SideStore FAQ](https://docs.sidestore.io/docs/faq).


## Stuck loading when opening or signing in

Update to Build 36 or later. The account service needs an internet connection; sign in before following airplane-mode device-setup prompts. With this update, stalled account requests have a 20-second total network limit and sign-in has a Cancel button.

1. Confirm a website opens on the iPhone using the current Wi-Fi/mobile connection.
2. If sign-in stalls, tap **Cancel sign-in**, check connectivity, then try again. Use your Roam Control credentials here; the Apple Account used by iloader/SideStore is separate.
3. A timeout should return an explanation rather than keep spinning. Saved sessions still survive ordinary offline/server failures.
4. If you do not see Cancel while signing in, check that you installed the new IPA over the existing app with the same signing account.
5. If it still fails, send the exact screen/error, phone model, iOS version, build number, time of the attempt and whether a normal website loaded. Do not send passwords or pairing files.

These recovery controls do not prove every reported loading issue has the same cause. Device preparation, route search and third-party apps have separate failure modes.


## Keeping your Roam Control account signed in

Enable **Stay logged in** when signing in. Valid sessions automatically renew periodically when the app successfully connects, so regular active users do not face a fixed sign-in deadline. A session that has already expired after extended inactivity, been explicitly signed out, or been revoked still requires authentication. Session expiry does not delete the account or prevent a fresh password sign-in.

Build 37 retains saved login during unrecognized gateway/access errors instead of treating every HTTP 401/403 as account revocation. Confirmed invalid sessions still sign out. If you reinstall or re-sign, use the same signing Apple Account and install over the existing app; a different signing identity/bundle can make the old Keychain record unavailable.

Apple's separate seven-day signing expiry still requires SideStore refresh. It cannot be extended by the Roam Control account server. See the [SideStore FAQ](https://docs.sidestore.io/docs/faq).
