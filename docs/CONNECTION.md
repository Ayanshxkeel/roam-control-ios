# Roam Control connection guide

[Download the beta](https://ayanshxkeel.github.io/roam-control-ios/) · [Release files](https://github.com/Ayanshxkeel/roam-control-ios/releases/tag/v2.0.0-beta.8)

## Choose an edition

| Edition | What it does | What you need |
| --- | --- | --- |
| iPhone, standard | Maps, route planning, fixed locations, walking, flight and community features | iOS 17.4+, app signing, a pairing file for this iPhone, Developer Mode, and a compatible external local VPN |
| iPhone, experimental local VPN | Same iPhone app with an embedded development tunnel | The same device setup, plus Apple provisioning for both targets with Packet Tunnel enabled. No external VPN app is required for the Roam Control link when this works. |
| Samsung and Android | Search, tap a map pin, test a fixed location and walk with the joystick | Android 10+, permission to install the APK and selection as the mock location app |
| Browser preview | Play, pause, scrub and switch between three illustrated routes | Chrome, Safari or another modern browser. The preview only changes the marker on the page. |

Use your own test device. Simulations can affect other apps that read location. Verify your actual location after stopping. Do not rely on simulated coordinates for navigation or emergencies. The local VPN connects to the current iPhone only. It does not provide an internet VPN or change your public IP.

## iPhone

1. Download the **standard IPA** for normal signing or read [the experimental signing guide](LOCAL_TUNNEL.md) before choosing the VPN edition. A downloaded IPA needs signing and installation. Opening the file in Chrome alone will not install it. For the standard build, see [computer and SideStore setup](SETUP.md). A free Personal Team cannot provision the embedded VPN.
2. If you already installed Roam Control, use the same Apple Account and app identifier to keep your data where possible. If iOS says **No Longer Available**, renew the signature or reinstall over the same app. The VPN cannot refresh signatures.
3. Keep the phone unlocked on Wi-Fi. In Roam Control, open the sliders beside search, select **Import Pairing Record** and choose a record for this iPhone. Keep the file private.
4. In the VPN edition, tap **Connect** and review the iOS permission prompt. In the standard edition, connect the external local VPN manually. The [LocalDevVPN developer](https://github.com/jkcoxson/LocalDevVPN#download) says Apple removed it from the store and previous users can check their App Store purchases. Use default device address 10.7.1.1 and tunnel address 10.7.0.1. Connecting may interrupt another VPN.
5. Tap **Test connection**. Allow Local Network access for pairing discovery. The test checks the tunnel, pairing and developer support. It can download developer files and mount an image. It does not set a simulated location. If the check succeeds, test a single pin before a route.
6. Leave **Pairing port** on **Auto** unless you have verified the port advertised by this phone. Automatic selection considers only this device's local addresses and falls back to 49152. If discovery is unavailable, reconnect to Wi-Fi, check Local Network permission, or enter the phone's known pairing port. Do not use a value from another device.

### When a check fails

- **No local connection** — confirm the VPN shows connected and uses the default addresses. Confirm Developer Mode is on. Avoid running a second VPN.
- **Pairing failed** — check the port, then generate a fresh pairing record for this phone on a trusted computer. Use **Replace Pairing Record**. Never upload a pairing record or enter account credentials in an issue.
- **Developer support** — keep the phone unlocked with internet access. Reset support files only if the image download or mount repeatedly fails.
- **Built-in VPN unavailable** — ensure the extension is embedded and both signed profiles contain Packet Tunnel. An installer that removes extensions cannot provide the integrated VPN. See [Apple's guidance](https://developer.apple.com/documentation/technotes/tn3120-expected-use-cases-for-network-extension-packet-tunnel-providers) on unsupported packet reinjection.

## Samsung and Android

1. Use Chrome to download the APK. Open the file and approve installation from Chrome if you trust this release and your device permits it. Remove the install permission afterward.
2. On a Galaxy, open **Settings → About phone → Software information** and tap **Build number** seven times. In **Developer options → Select mock location app**, select **Roam Control**. Turn on Location. USB debugging is unnecessary.
3. Sign in with a Roam Control account. Search, enter coordinates, or select a point. Use **Start simulation**, review the destination check-in and use the joystick during an active session. The check-in sends the destination you enter to the owner. Sharing your phone's GPS with the owner is not required.
4. Tap **Stop & restore** in the app or notification. Sessions automatically stop after 30 minutes. If necessary, clear the selected mock location app and verify your position.

Android uses the platform mock provider. Apps decide whether to accept simulated positions. The Android beta does not yet include the iPhone route planner, owner dashboard, flight simulation, Community map, or impact alerts.
