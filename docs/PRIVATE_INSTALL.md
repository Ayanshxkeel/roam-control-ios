# Install the native VPN edition on registered iPhones

Roam Control can package its [built-in VPN](LOCAL_TUNNEL.md) and a private over-the-air installation page together. This path uses Apple's [registered-device distribution](https://developer.apple.com/help/account/provisioning-profiles/create-an-ad-hoc-provisioning-profile) and [manifest export](https://help.apple.com/xcode/mac/current/en.lproj/devde46df08a.html). It requires a signing team with Packet Tunnel access, the target iPhone on both profiles and private HTTPS hosting. It cannot install a public unsigned download or activate an expired profile.

## On the Mac

1. In Xcode, sign in to an eligible Apple Developer Program team. Register the test iPhone with the team. Use the same team for both targets. The app ID is `com.ayanshxkeel.roamcontrol2` and the extension adds `.localtunnel`. If these identifiers are unavailable, update both project specs and the bundle identifier in the installer script before building.
2. Enable Network Extensions with Packet Tunnel for both targets. Configure development and distribution signing through Xcode. Use the original team and bundle ID when updating an existing installation. Changing teams can prevent an in-place update.
3. Use a trusted computer to generate a pairing file for this iPhone if the app doesn't already have one. See the [pairing tool](https://github.com/jkcoxson/idevice_pair). Transfer the file privately to Files on this iPhone. Never upload it to the installer or the repository.
4. Install XcodeGen and run `bash scripts/fetch-idevice.sh` if the pinned library is absent. From the repository root, set the example values below to the real team and the private, version-specific HTTPS directory where the installation files will be served.

```sh
python3 scripts/iphone_install.py \
  --team TEAMIDHERE \
  --base-url https://private.example/registered/build58/ \
  --output ../roam-private-58
```

The script regenerates the Xcode project from `project-vpn.yml`, archives both targets, exports using Release Testing and checks both code signatures and provisioning profiles. It checks for a common registered device. To check one particular phone, set `ROAM_TEST_DEVICE` locally to that phone’s UDID. The optional `--allow-provisioning-updates` flag allows Xcode to manage team signing resources. Leave it off if using existing signing assets only. To use a signed export already made with the same manifest settings, pass `--exported` and the export folder.

## Private hosting

- Only after export succeeds, serve the five files in the output folder from the specified HTTPS directory. This tool does not upload anything. Use a trusted certificate. Serve the plist as `application/xml`, IPA as `application/octet-stream` and images as `image/png`. Ensure the iOS installer can retrieve each asset directly without a browser session or a login redirect.
- Keep signed IPAs off public GitHub Pages and public releases. Profiles contain device identifiers. Use private distribution with time-limited access and share the installation page only with the intended testers. Never put Apple credentials, signing keys or pairing files in the web folder.
- Check the hosted installation on one registered device before inviting other testers. The test build and the browser handoff require verification on physical iOS. Apple's [packet tunnel guidance](https://developer.apple.com/documentation/technotes/tn3120-expected-use-cases-for-network-extension-packet-tunnel-providers) places local packet reinjection outside the supported use cases. Successful signing does not guarantee this connection will work on every iOS release.

## On the iPhone

Open the private HTTPS link and tap **Install on this iPhone**. If Chrome doesn't display the iOS install prompt, open that same link in Safari. If installation fails, check device registration, expiry, both profiles and the hosting URLs. The public IPA by itself will not perform this step.

Enable Developer Mode if needed and open Roam Control. Import the pairing file from Files once. Use **Settings → Test connection** while on Wi-Fi and approve the built-in VPN prompt if you want to connect. Test with the cable unplugged. Check **Stop & Restore** on the test phone before trying the [mobile-data handoff](CONNECTION.md). No separate VPN app, iloader or SideStore is needed for this signed route.

When the profile expires, issue a new signed build. A pairing file may also need replacing after an iOS update. Keep the current installation until you know the update is signed for the same team and device.
