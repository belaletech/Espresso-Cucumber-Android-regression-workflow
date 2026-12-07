#!/usr/bin/env bash
# Builds the demo app and the three test APKs, then copies them to dist/ with clear names.
source "$(dirname "$0")/_lib.sh"
cd "$ROOT"
./gradlew --no-daemon :app:assembleDebug :suites:cucumber4:assembleDebug \
  :suites:cucumber7:assembleDebug :suites:espresso:assembleDebug
mkdir -p dist
cp app/build/outputs/apk/debug/app-debug.apk                       dist/app-debug.apk
cp suites/cucumber4/build/outputs/apk/debug/cucumber4-debug.apk    dist/cucumber4-tests.apk
cp suites/cucumber7/build/outputs/apk/debug/cucumber7-debug.apk    dist/cucumber7-tests.apk
cp suites/espresso/build/outputs/apk/debug/espresso-debug.apk      dist/espresso-plain-tests.apk
echo; echo "APKs ready in dist/:"; ls -l dist/*.apk
