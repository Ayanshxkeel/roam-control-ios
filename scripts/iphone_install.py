"""Produce a private HTTPS installer for registered iPhones using Apple's signed export."""
import argparse
import datetime
import html
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
from urllib.parse import quote, urlsplit
import zipfile

ROOT = Path(__file__).resolve().parents[1]
ENTITLEMENT = "com.apple.developer.networking.networkextension"
POINT = "com.apple.networkextension.packet-tunnel"
BUNDLE = "com.ayanshxkeel.roamcontrol2"
IPA = "RoamControl.ipa"


def need(ok, reason):
    if not ok:
        raise ValueError(reason)


def directory(url):
    value = urlsplit(url)
    need(value.scheme == "https" and value.hostname and not value.username and not value.password
         and not value.query and not value.fragment and re.fullmatch(r"https://[a-zA-Z0-9.:-]+/[\w./~-]*", url)
         and ".." not in value.path.split("/"), "Use a private HTTPS directory without a query or fragment.")
    return url.rstrip("/") + "/"


def export_options(team, base):
    return dict(method="release-testing", teamID=team, signingStyle="automatic", thinning="<none>",
                manifest=dict(appURL=base + IPA, displayImageURL=base + "icon.png",
                              fullSizeImageURL=base + "icon-large.png"))


def validate_bundle(app, extension):
    need(app.get("CFBundleIdentifier") == BUNDLE, "Wrong Roam Control app identifier.")
    need(extension.get("CFBundleIdentifier") == BUNDLE + ".localtunnel", "Wrong VPN identifier.")
    need(app.get("CFBundleVersion") and app["CFBundleVersion"] == extension.get("CFBundleVersion"),
         "App and VPN builds differ.")
    need(extension.get("NSExtension", {}).get("NSExtensionPointIdentifier") == POINT,
         "The VPN component is not a Packet Tunnel extension.")


def validate_profile(profile, signed, team, identifier):
    need(team in profile.get("TeamIdentifier", []), "Provisioning team mismatch.")
    need(profile.get("ExpirationDate", datetime.datetime.min) > datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None),
         "Expired Apple profile.")
    devices = set(profile.get("ProvisionedDevices", []))
    need(devices and not profile.get("ProvisionsAllDevices"), "Use a registered-device test profile.")
    for permissions in (profile.get("Entitlements", {}), signed):
        app_id = permissions.get("application-identifier", "")
        need(app_id.partition(".")[2] == identifier and
             permissions.get("com.apple.developer.team-identifier") == team,
             "App ID or team mismatch in Apple signing.")
        need("packet-tunnel-provider" in permissions.get(ENTITLEMENT, []),
             "Both targets need Packet Tunnel permission.")
        need(not permissions.get("get-task-allow", False), "Export with Release Testing, not debug signing.")
    need(signed["application-identifier"] == profile["Entitlements"]["application-identifier"],
         "Signed app does not match the profile.")
    return devices


def signing_data(bundle, team, identifier):
    profile = bundle / "embedded.mobileprovision"
    need(profile.is_file(), "No Apple provisioning profile. Unsigned packages cannot be installed this way.")
    subprocess.run(["codesign", "--verify", "--strict", str(bundle)], check=True)
    def decoded(command):
        return plistlib.loads(subprocess.check_output(command, stderr=subprocess.PIPE))
    metadata = decoded(["security", "cms", "-D", "-i", str(profile)])
    signed = decoded(["codesign", "-d", "--entitlements", "-", str(bundle)])
    return validate_profile(metadata, signed, team, identifier)


def verify(ipa, team, work):
    unpacked = work / "unpacked"
    with zipfile.ZipFile(ipa) as archive:
        for item in archive.infolist():
            path = Path(item.filename)
            need(not path.is_absolute() and ".." not in path.parts, "Unsafe archive path.")
        archive.extractall(unpacked)
        for item in archive.infolist():
            if not item.is_dir() and (item.external_attr >> 16) & 0o111:
                (unpacked / item.filename).chmod(0o755)
    apps = list((unpacked / "Payload").glob("*.app"))
    need(len(apps) == 1, "Expected one iPhone app.")
    app = apps[0]
    tunnel = app / "PlugIns" / "RoamLocalTunnel.appex"
    need(tunnel.is_dir(), "The VPN extension is missing. Rebuild using project-vpn.yml.")
    info = plistlib.loads((app / "Info.plist").read_bytes())
    validate_bundle(info, plistlib.loads((tunnel / "Info.plist").read_bytes()))
    eligible = signing_data(tunnel, team, BUNDLE + ".localtunnel") & signing_data(app, team, BUNDLE)
    need(eligible, "The profiles have no registered device in common.")
    if os.environ.get("ROAM_TEST_DEVICE"):
        need(os.environ["ROAM_TEST_DEVICE"] in eligible, "The test device is missing from a profile.")
    print("Validated both signatures and profiles. Eligible devices:", len(eligible))
    return info


def validate_manifest(manifest, info, base):
    items = manifest.get("items", [])
    need(len(items) == 1, "Expected one installation item.")
    meta = items[0].get("metadata", {})
    need(meta.get("kind") == "software" and meta.get("bundle-identifier") == BUNDLE and
         meta.get("bundle-version") in [info["CFBundleVersion"], info["CFBundleShortVersionString"]],
         "Manifest identifies a different app or version.")
    assets = items[0].get("assets", [])
    expected = {"software-package": base + IPA, "display-image": base + "icon.png",
                "full-size-image": base + "icon-large.png"}
    need(len(assets) == len(expected) and {a.get("kind"): a.get("url") for a in assets} == expected,
         "The export contains unexpected asset URLs.")


def install_page(base, build):
    target = "itms-services://?action=download-manifest&url=" + quote(base + "manifest.plist", safe="")
    return (ROOT / "scripts" / "iphone-install.html").read_text().replace(
        "{{LINK}}", html.escape(target, quote=True)).replace("{{BUILD}}", html.escape(str(build)))


def export(args, work):
    base, team = directory(args.base_url), args.team
    need(not args.output.exists(), "Choose a new destination. Existing releases are never overwritten.")
    if args.exported:
        exported = args.exported
    else:
        if not args.allow_provisioning_updates:
            available = subprocess.check_output(["security", "find-identity", "-v", "-p", "codesigning"], text=True)
            need(re.search(r"(?m)^\s*\d+\)\s+", available), "No local signing identity found. Configure signing in Xcode.")
        generator = os.environ.get("XCODEGEN") or shutil.which("xcodegen")
        need(generator, "Set XCODEGEN to the XcodeGen executable or install XcodeGen.")
        need((ROOT / "Vendor/idevice/libidevice_ffi.a").is_file(), "Run bash scripts/fetch-idevice.sh first.")
        subprocess.run([generator, "generate", "--spec", "project-vpn.yml"], cwd=ROOT, check=True)
        archive = work / "Roam.xcarchive"
        options = work / "ExportOptions.plist"
        options.write_bytes(plistlib.dumps(export_options(team, base)))
        exported = work / "export"
        xcode = ["xcodebuild", "-quiet"]
        if args.allow_provisioning_updates:
            xcode.append("-allowProvisioningUpdates")
        subprocess.run(xcode + ["archive", "-project", "Waypoint.xcodeproj", "-scheme", "Waypoint",
                       "-destination", "generic/platform=iOS", "-configuration", "Release",
                       "-archivePath", str(archive), "DEVELOPMENT_TEAM=" + team], cwd=ROOT, check=True)
        subprocess.run(xcode + ["-exportArchive", "-archivePath", str(archive),
                       "-exportOptionsPlist", str(options), "-exportPath", str(exported)], cwd=ROOT, check=True)
    packages = list(exported.glob("*.ipa"))
    need(len(packages) == 1, "Export a single unthinned IPA.")
    info = verify(packages[0], team, work)
    manifest = exported / "manifest.plist"
    validate_manifest(plistlib.loads(manifest.read_bytes()), info, base)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=args.output.parent) as stage:
        files = Path(stage) / "web"
        files.mkdir(mode=0o700)
        shutil.copyfile(packages[0], files / IPA)
        shutil.copyfile(manifest, files / "manifest.plist")
        for size, name in ((57, "icon.png"), (512, "icon-large.png")):
            subprocess.run(["sips", "-Z", str(size), str(ROOT / "website/public/roam-touch.png"),
                            "--out", str(files / name)], check=True, stdout=subprocess.DEVNULL)
        (files / "index.html").write_text(install_page(base, info["CFBundleVersion"]))
        files.rename(args.output)
    print("Private installer prepared locally. Nothing was uploaded.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--team", required=True, help="Apple Developer team ID")
    parser.add_argument("--base-url", required=True, help="Private HTTPS release directory")
    parser.add_argument("--output", type=Path, required=True, help="New private folder outside the public website")
    parser.add_argument("--exported", type=Path, help="Use a pre-existing signed Xcode export with a manifest")
    parser.add_argument("--allow-provisioning-updates", action="store_true",
                        help="Allow Xcode to manage team certificates and profiles during export")
    args = parser.parse_args()
    try:
        need(re.fullmatch("[A-Z0-9]{10}", args.team), "Provide a valid Apple team ID.")
        need(ROOT not in args.output.resolve().parents, "Keep signed packages outside the public repository.")
        with tempfile.TemporaryDirectory() as scratch:
            export(args, Path(scratch))
    except (ValueError, OSError, subprocess.CalledProcessError, zipfile.BadZipFile, plistlib.InvalidFileException) as exc:
        parser.exit(1, "Installer unavailable. " + str(exc) + "\n")
