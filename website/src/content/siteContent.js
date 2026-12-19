const github = "https://github.com/Ayanshxkeel/roam-control-ios";
export const androidTag = "android-v1.0.1";
export const tag = "v2.0.0-beta.10";
export const links = {
  github,
  releases: `${github}/releases`,
  fullSetup: `${github}/blob/main/docs/CONNECTION.md`,
  sideStore: "https://docs.sidestore.io/docs/installation/install.html",
  developerMode: "https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device",
  pairingTool: "https://github.com/jkcoxson/idevice_pair",
  samsung: "https://www.samsung.com/us/support/troubleshoot/TSG10001913/",
  developerOptions: "https://developer.android.com/studio/debug/dev-options",
  contributing: `${github}/blob/main/CONTRIBUTING.md`,
  security: `${github}/blob/main/SECURITY.md`,
  license: `${github}/blob/main/LICENSE`,
};
export const fileNames = {
  ios: "Roam-Control-Build58.ipa",
  vpn: "Roam-Control-Build58-VPN.ipa",
  android: "Roam-Control-Android.apk",
};

export const setup = {
  ios: [
    {
      title: "Download the IPA",
      text: "Save the iPhone file in Chrome. iOS requires a signed app, so tapping the file in Downloads won’t install it. For a first install, have a Mac or Windows PC and USB cable ready.",
    },
    {
      title: "Sign and install",
      text: "On your computer, use iloader to set up SideStore with your Apple Account. Follow the trust and Developer Mode prompts on your iPhone. Refresh SideStore once, then add the IPA in My Apps.",
      actions: [["SideStore guide", links.sideStore], ["Developer Mode", links.developerMode]],
    },
    {
      title: "Pair your iPhone",
      text: "Import this phone’s pairing record from SideStore or Files and keep it private. The standard IPA needs a compatible local VPN. Previous LocalDevVPN users can check their App Store purchases. Open Settings in Roam Control to test your connection.",
      actions: [["Full iPhone guide", links.fullSetup]],
    },
  ],
  android: [
    {
      title: "Download the APK",
      text: "In Chrome on your Android phone, save the Android file. Open Downloads and tap the APK to start installation.",
    },
    {
      title: "Install on your phone",
      text: "If asked, allow installs from Chrome for this download only. Select Install. You can turn that permission off again afterward.",
      actions: [["Samsung installation help", links.samsung]],
    },
    {
      title: "Choose your mock location app",
      text: "On a Galaxy, go to Settings → About phone → Software information. Tap Build number seven times, then open Developer options → Select mock location app and choose Roam Control. Android beta supports fixed pins, place search and joystick walking. Route planning is currently on iPhone.",
      actions: [["Android developer options", links.developerOptions]],
    },
  ],
};
