# Roam Control local tunnel for iPhone development

Roam Control can embed a Network Extension for testing on a paired iPhone. The extension routes one virtual IPv4 host, `10.7.0.1/32`, to the same iPhone, using interface address `10.7.1.1/32`. The packet handler validates the address pair and IPv4 header and swaps source and destination addresses. It keeps the TCP or UDP ports intact for the local developer services. It has no remote server, DNS override, user traffic logs or external sockets. It offers no internet privacy or public IP address change. Other app features such as account sign-in still use their existing internet connections.

**Experimental developer build.** Apple's [TN3120](https://developer.apple.com/documentation/technotes/tn3120-expected-use-cases-for-network-extension-packet-tunnel-providers) describes local packet reinjection as outside the intended use of a packet tunnel. An iOS update could prevent this from working. Entitlement availability or a successful compilation does not establish App Store eligibility or compatibility on a particular iPhone.

**Credit.** This independent implementation is based on the local routing approach of StosVPN and [LocalDevVPN](https://github.com/jkcoxson/LocalDevVPN) by the SideStore Team, Stossy11 and jkcoxson. Their [license](https://github.com/jkcoxson/LocalDevVPN/blob/main/LICENSE) is reproduced below for reference.

## Browser installation for registered testers

See [Private installation](PRIVATE_INSTALL.md) for the signed export and HTTPS installation page. The integrated build uses Files for pairing and starts its VPN during **Test connection**. A missing extension produces a package error instead of asking you to install another app.

## Build and sign for a physical test device

1. Use Xcode, XcodeGen and an Apple Developer Program team with **Network Extensions → Packet Tunnel** available on both app identifiers. See [Apple's capability matrix](https://developer.apple.com/help/account/reference/supported-capabilities-ios) and [configuring Network Extensions](https://developer.apple.com/documentation/xcode/configuring-network-extensions). A free Personal Team or a standard re-signing flow that strips entitlements cannot enable this extension.
2. From the repository root, prepare the dependencies and select the extension build.

   ```sh
   bash scripts/fetch-idevice.sh
   xcodegen generate --spec project-vpn.yml
   open Waypoint.xcodeproj
   ```

3. Select the same signing team on **Waypoint** and **RoamLocalTunnel**. Choose explicit identifiers owned by the team. The extension must use the app identifier plus `.localtunnel`. Confirm both provisioning profiles include `com.apple.developer.networking.networkextension` with `packet-tunnel-provider`. Leave the embedded product named `RoamLocalTunnel.appex`.
4. Install the **Waypoint** scheme on a registered test iPhone with Developer Mode on. Use an up-to-date pairing file for that same iPhone. Keep it private. Pairing and developer support files remain necessary even with a working VPN.
5. To switch back to the standard project, regenerate with `xcodegen generate --spec project.yml`. This replaces the generated Xcode project. Save any custom build settings in the relevant specification first. The standard build has no embedded tunnel and requires a compatible external link. The [LocalDevVPN maintainer](https://github.com/jkcoxson/LocalDevVPN#download) reports its App Store version was withdrawn and that previous users can check their purchase history.

## Test on the phone

- Check that no other device on the network needs `10.7.0.1`. Connections to that exact address are redirected while the tunnel runs. Starting a VPN can interrupt another active VPN.
- Choose **Built-in VPN → Connect** in Roam Control. iOS asks for permission to add the configuration. Test declining first and confirm an error appears. Retry and approve the iOS prompt only if you want the local configuration installed.
- Confirm the app shows **Connected** and ordinary web browsing still works. Complete pairing and check the device setup succeeds on Wi-Fi. A connected VPN alone does not verify pairing.
- After testing, choose **Stop & Restore**, check your position independently, then disconnect the local tunnel. Verify its status also changes in Settings. Reconnect and confirm that the app reuses its existing profile. Remove the Roam Control VPN configuration from iOS Settings when no longer needed.
- If iOS denies the connection, check signing on **both** targets, the extension identifier, whether another VPN is active, and whether a device management policy blocks adding VPNs. The simulator cannot verify the packet path.

`bash scripts/run-regressions.sh` includes local packet tests covering one-host routing, address reversal, transport preservation, malformed and truncated data, and unrelated traffic. These tests run in memory. A signed physical iPhone is needed for the final connection check.

## Upstream attribution and license

```text
StosVPN License

Copyright (c) 2025 SideStore Team

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

**Attribution is clearly given** to the original project and author(s) in a
prominent place (e.g., README, About page, or documentation).

Any derived project **must clearly state** that it is **based on** or **uses
code from** the original project.

Redistribution, rebranding, or publishing of the **entire project** (or a
substantially similar copy) under the same or similar name or branding,
**without explicit written permission**, is **prohibited**.

This clause is intended to prevent unauthorized re-uploads, clones, or
misrepresentation of the original work.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```
