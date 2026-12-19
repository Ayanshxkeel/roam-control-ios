import datetime
import html
import plistlib
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from urllib.parse import parse_qs, urlsplit

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import iphone_install as installer

base = "https://private.example/registered/build58/"
team = "TEST000001"
app_id = installer.BUNDLE
info = dict(CFBundleIdentifier=app_id, CFBundleVersion="58", CFBundleShortVersionString="2.0")
extension = dict(CFBundleIdentifier=app_id+".localtunnel", CFBundleVersion="58",
                 NSExtension={"NSExtensionPointIdentifier": installer.POINT})


class InstallerTests(unittest.TestCase):
    def test_private_site(self):
        for url in ["http://private.example/install", "https://example.com/#f", "file:///tmp/test",
                    "https://x:y@example.com/install", "https://example.com/../app", "https://example.com/?id=1"]:
            with self.assertRaises(ValueError):
                installer.directory(url)
        self.assertEqual(installer.directory(base[:-1]), base)
        options = installer.export_options(team, base)
        self.assertEqual(options["method"], "release-testing")
        self.assertEqual(options["manifest"]["appURL"], base + installer.IPA)
        page = installer.install_page(base, "58")
        self.assertNotIn("{{", page)
        target = urlsplit(html.unescape(page.split('href="')[1].split('"')[0]))
        self.assertEqual(target.scheme, "itms-services")
        self.assertEqual(parse_qs(target.query), {"action": ["download-manifest"], "url": [base+"manifest.plist"]})

    def test_manifest(self):
        meta = {"bundle-identifier": app_id, "bundle-version": "58", "kind": "software"}
        assets = [{"kind": name, "url": base + file} for name, file in
                  [("software-package", installer.IPA), ("display-image", "icon.png"), ("full-size-image", "icon-large.png")]]
        document = {"items": [{"metadata": meta, "assets": assets}]}
        installer.validate_manifest(document, info, base)
        assets[0]["url"] = "https://unrelated.example/file"
        with self.assertRaises(ValueError):
            installer.validate_manifest(document, info, base)

    def test_matching_targets(self):
        installer.validate_bundle(info, extension)
        for change in [dict(CFBundleVersion="57"), dict(NSExtension={}), dict(CFBundleIdentifier=app_id)]:
            with self.assertRaises(ValueError):
                installer.validate_bundle(info, {**extension, **change})

    def test_permissions(self):
        signed = {"com.apple.developer.team-identifier": team, "application-identifier": team+"."+app_id,
                  installer.ENTITLEMENT: ["packet-tunnel-provider"]}
        profile = dict(TeamIdentifier=[team], Entitlements=signed, ProvisionedDevices=["unit-test"],
                       ExpirationDate=datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)+datetime.timedelta(days=1))
        self.assertEqual(installer.validate_profile(profile, signed, team, app_id), {"unit-test"})
        for change in [dict(TeamIdentifier=["unknown"]), dict(ProvisionedDevices=[]), dict(ProvisionsAllDevices=True),
                       dict(ExpirationDate=datetime.datetime.min), dict(Entitlements={})]:
            with self.assertRaises(ValueError):
                installer.validate_profile({**profile, **change}, signed, team, app_id)
        for change in [{"get-task-allow": True}, {installer.ENTITLEMENT: []}, {"application-identifier": "wrong"}]:
            with self.assertRaises(ValueError):
                installer.validate_profile(profile, {**signed, **change}, team, app_id)

    def test_no_unsigned_output(self):
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            ipa = root / "unsigned.ipa"
            with zipfile.ZipFile(ipa, "w") as archive:
                app = "Payload/Waypoint.app/"
                archive.writestr(app+"Info.plist", plistlib.dumps(info))
                archive.writestr(app+"PlugIns/RoamLocalTunnel.appex/Info.plist", plistlib.dumps(extension))
            with self.assertRaisesRegex(ValueError, "No Apple provisioning profile"):
                installer.verify(ipa, team, root)


if __name__ == "__main__":
    unittest.main()
