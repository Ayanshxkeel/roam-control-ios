#!/bin/bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
: "${JAVA_HOME:?Set JAVA_HOME to JDK 17}"
: "${ANDROID_JAR:?Path to the SDK 36 android.jar}"
: "${BUILD_TOOLS:?Path to the SDK build-tools 36.0.0 directory}"
: "${ROAM_SIGNING_DIR:?Set a private signing directory outside the repository}"
export PATH="$JAVA_HOME/bin:$BUILD_TOOLS:$PATH"
mkdir -p "$ROAM_SIGNING_DIR" build
key="$ROAM_SIGNING_DIR/roam-release.jks"
pass="$ROAM_SIGNING_DIR/roam-release.pass"
if [[ ! -e "$key" && ! -e "$pass" ]]; then
    openssl rand -hex 32 > "$pass"
    keytool -genkeypair -storetype PKCS12 -keystore "$key" -alias roam -keyalg RSA -keysize 3072 \
      -validity 10000 -dname "CN=Roam Control" -storepass:file "$pass" -keypass:file "$pass"
fi
tmp=$(mktemp -d "$PWD/build/intermediate.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/classes" "$tmp/dex" "$tmp/gen" "$tmp/tests"
javac --release 11 -d "$tmp/tests" src/com/ayanshxkeel/roamcontrol/Geo.java tests/GeoTest.java
java -ea -cp "$tmp/tests" com.ayanshxkeel.roamcontrol.GeoTest
aapt2 compile --dir res -o "$tmp/res.zip"
aapt2 link -I "$ANDROID_JAR" --manifest AndroidManifest.xml --java "$tmp/gen" -o "$tmp/base.apk" "$tmp/res.zip"
javac --release 11 -encoding UTF-8 -classpath "$ANDROID_JAR" -d "$tmp/classes" src/com/ayanshxkeel/roamcontrol/*.java "$tmp/gen"/com/ayanshxkeel/roamcontrol/R.java
jar cf "$tmp/program.jar" -C "$tmp/classes" .
d8 --release --min-api 29 --lib "$ANDROID_JAR" --output "$tmp/dex" "$tmp/program.jar"
zip -qj "$tmp/base.apk" "$tmp/dex/classes.dex"
zipalign -f -p 4 "$tmp/base.apk" "$tmp/aligned.apk"
apksigner sign --ks "$key" --ks-key-alias roam --ks-pass "file:$pass" --v4-signing-enabled false --out "$tmp/Roam-Control-Android.apk" "$tmp/aligned.apk"
apksigner verify --verbose --print-certs "$tmp/Roam-Control-Android.apk"
zipalign -c 4 "$tmp/Roam-Control-Android.apk"
mv "$tmp/Roam-Control-Android.apk" build/Roam-Control-Android.apk
