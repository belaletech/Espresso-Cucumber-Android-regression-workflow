#!/usr/bin/env bash
# Builds the demo app and the demo test APKs (Gradle project in demo/), then copies them to dist/.
# Usage: scripts/build.sh            the app + 3 main test APKs
#        scripts/build.sh --extra    also the extra regression APKs (F1-F3)
# Needs JDK 17+ and the Android SDK (Platform 35, Build-Tools 36.0.0). Not needed if you bring your own APKs.
source "$(dirname "$0")/_lib.sh"
extra=false; [ "${1:-}" = "--extra" ] && extra=true
cd "$ROOT/demo"
if [ ! -f local.properties ] && [ -z "${ANDROID_HOME:-}${ANDROID_SDK_ROOT:-}" ]; then
  die "Gradle does not know where the Android SDK is. Run: cp demo/local.properties.example demo/local.properties and set sdk.dir (or export ANDROID_HOME)."
fi
tasks=(:app:assembleDebug :suites:cucumber4:assembleDebug :suites:cucumber7:assembleDebug :suites:espresso:assembleDebug)
$extra && tasks+=(:extra:f1-cucumber4-runner:assembleDebug :extra:f2-dup-cucumber4:assembleDebug
                  :extra:f2-dup-cucumber7:assembleDebug :extra:f3-comma-cucumber7:assembleDebug)
./gradlew --no-daemon "${tasks[@]}"
mkdir -p "$ROOT/dist"
cp app/build/outputs/apk/debug/app-debug.apk                    "$ROOT/dist/app-debug.apk"
cp suites/cucumber4/build/outputs/apk/debug/cucumber4-debug.apk "$ROOT/dist/cucumber4-tests.apk"
cp suites/cucumber7/build/outputs/apk/debug/cucumber7-debug.apk "$ROOT/dist/cucumber7-tests.apk"
cp suites/espresso/build/outputs/apk/debug/espresso-debug.apk   "$ROOT/dist/espresso-plain-tests.apk"
if $extra; then
  for m in f1-cucumber4-runner f2-dup-cucumber4 f2-dup-cucumber7 f3-comma-cucumber7; do
    cp "extra/$m/build/outputs/apk/debug/$m-debug.apk" "$ROOT/dist/extra-$m.apk"
  done
fi
echo; echo "APKs ready in dist/:"; ls -l "$ROOT"/dist/*.apk
