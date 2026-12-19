# Roam Control for Android

Android 10 or newer. Install and use the APK using the [connection guide](../docs/CONNECTION.md). This client uses the existing Roam Control account service. It stores session tokens with Android Keystore, uses system geocoding, displays attributed OpenStreetMap tiles, and uses the user-selected Android test location provider. Place searches and map tile requests go to their respective providers.

## Build

Set JAVA_HOME to JDK 17, ANDROID_JAR to the Android 36 platform jar, BUILD_TOOLS to the Android 36.0.0 build tools folder, and ROAM_SIGNING_DIR to a private directory outside the checkout. Run `bash android/build.sh` from the repository root. This runs the geographic unit tests, builds, signs and verifies `android/build/Roam-Control-Android.apk`. No Gradle project or third-party location SDK is required.

The first run creates a private release key and password if neither is present. Keep both files private and securely backed up. Use the same signing key and increment the version code to distribute an update. Never publish the signing directory.
