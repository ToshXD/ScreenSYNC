
#!/usr/bin/env bash
set -euo pipefail

SDK="${ANDROID_SDK:-${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}}"
BT="$SDK/build-tools/36.0.0"
JAR="$SDK/platforms/android-36/android.jar"
HERE="$(cd "$(dirname "$0")" && pwd)"
OUT="$HERE/build"
KS="$HOME/.android/debug.keystore"

AAPT2="$BT/aapt2"
D8="$BT/d8"
ZIPALIGN="$BT/zipalign"
APKSIGNER="$BT/apksigner"

mkdir -p "$OUT/classes" "$HOME/.android"

if [ ! -f "$KS" ]; then
  keytool -genkeypair \
    -keystore "$KS" \
    -storepass android \
    -alias androiddebugkey \
    -keypass android \
    -dname "CN=Android Debug,O=Android,C=US" \
    -keyalg RSA -keysize 2048 -validity 10000
fi

rm -rf "$OUT"
mkdir -p "$OUT/classes"

echo "[1/6] javac"
javac -encoding UTF-8 -classpath "$JAR" -d "$OUT/classes" \
  $(find "$HERE/src" -name '*.java')

echo "[2/6] d8 -> dex"
"$D8" --lib "$JAR" --output "$OUT" \
  $(find "$OUT/classes" -name '*.class')

echo "[3/6] aapt2 link"
"$AAPT2" link -o "$OUT/base.apk" -I "$JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  --min-sdk-version 30 --target-sdk-version 34

echo "[4/6] add classes.dex"
(cd "$OUT" && jar uf base.apk classes.dex)

echo "[5/6] zipalign"
"$ZIPALIGN" -f 4 "$OUT/base.apk" "$OUT/ledcycle-aligned.apk"

echo "[6/6] sign"
"$APKSIGNER" sign \
  --ks "$KS" \
  --ks-pass pass:android \
  --key-pass pass:android \
  --out "$OUT/ledcycle.apk" "$OUT/ledcycle-aligned.apk"

echo "Built: $OUT/ledcycle.apk"
