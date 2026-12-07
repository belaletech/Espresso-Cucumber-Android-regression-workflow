#!/usr/bin/env bash
# Shows what is installed or missing for each of the 4 ways. It never installs or changes anything.
# Usage: scripts/check-setup.sh
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ok()   { printf '  [OK]      %s\n' "$*"; }
miss() { printf '  [MISSING] %s\n' "$*"; }
info() { printf '  [INFO]    %s\n' "$*"; }
has()  { command -v "$1" >/dev/null 2>&1; }

sdk=""
for d in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$(sed -n 's/^sdk.dir=//p' "$ROOT/demo/local.properties" 2>/dev/null)" \
         "$HOME/Library/Android/sdk" "$HOME/Android/Sdk"; do
  [ -n "$d" ] && [ -d "$d" ] && { sdk="$d"; break; }
done
adb_bin="$(command -v adb || true)"; [ -z "$adb_bin" ] && [ -x "$sdk/platform-tools/adb" ] && adb_bin="$sdk/platform-tools/adb"

echo "System: $(uname -s) $(uname -m)  (macOS is tested; Linux should work but is not tested)"
echo
echo "== Common tools (all ways) =="
for t in bash curl jq python3; do has $t && ok "$t" || miss "$t (install it with your package manager)"; done
if [ -f "$ROOT/config.env" ]; then ok "config.env (your settings)"; else info "no config.env: the demo defaults from config.example.env are used"; fi

echo
echo "== Build the demo APKs (not needed if you bring your own APKs) =="
if has java; then
  v="$(java -version 2>&1 | head -1)"; major="$(sed -E 's/.*version "([0-9]+).*/\1/' <<<"$v")"
  [ "${major:-0}" -ge 17 ] 2>/dev/null && ok "Java: $v" || miss "Java 17 or newer (found: $v)"
else miss "Java 17 or newer (JDK). Android Studio includes one."; fi
if [ -n "$sdk" ]; then
  ok "Android SDK: $sdk"
  [ -d "$sdk/platforms/android-35" ] && ok "SDK Platform 35" || miss "SDK Platform 35 (Android Studio > SDK Manager > SDK Platforms > Android 15.0)"
  [ -d "$sdk/build-tools/36.0.0" ] && ok "Build-Tools 36.0.0" || miss "Build-Tools 36.0.0 (Android Studio > SDK Manager > SDK Tools)"
  if [ -f "$ROOT/demo/local.properties" ] || [ -n "${ANDROID_HOME:-}${ANDROID_SDK_ROOT:-}" ]; then ok "Gradle can find the SDK"
  else miss "demo/local.properties (cp demo/local.properties.example demo/local.properties, then set sdk.dir=$sdk)"; fi
else miss "Android SDK (install Android Studio)"; fi
n=$(ls "$ROOT"/dist/*.apk 2>/dev/null | wc -l | tr -d ' ')
[ "$n" -gt 0 ] && ok "dist/ has $n APK(s)" || info "dist/ is empty: run scripts/build.sh"

echo
echo "== Way 1: local emulator   and   Way 2: physical phone =="
if [ -n "$adb_bin" ]; then
  ok "adb: $("$adb_bin" version | head -1)"
  [ -z "$(command -v adb)" ] && info "adb is not on PATH. Add $(dirname "$adb_bin") to PATH."
  emus=0; phones=0
  while read -r s state _; do
    [ -n "$s" ] || continue
    if [ "$state" != device ]; then info "$s is $state"; continue; fi
    q="$("$adb_bin" -s "$s" shell getprop ro.kernel.qemu 2>/dev/null | tr -d '\r')"
    if [ "$q" = 1 ]; then emus=$((emus+1)); info "emulator connected: $s"; else phones=$((phones+1)); info "phone connected: $s"; fi
  done < <("$adb_bin" devices | tail -n +2)
  [ $emus -gt 0 ] && ok "Way 1 ready ($emus emulator)" || miss "Way 1: no emulator running (Android Studio > Device Manager > start one)"
  [ $phones -gt 0 ] && ok "Way 2 ready ($phones phone)" || miss "Way 2: no phone connected (USB debugging on, then: adb devices)"
else
  miss "adb (Android SDK platform-tools). Needed for Way 1 and Way 2."
fi

echo
echo "== Way 3: TestMu AI real devices (REST API)   and   Way 4: HyperExecute =="
[ -n "${LT_USERNAME:-}" ] && ok "LT_USERNAME is set" || miss "LT_USERNAME (export LT_USERNAME=\"your_username\")"
[ -n "${LT_ACCESS_KEY:-}" ] && ok "LT_ACCESS_KEY is set (value not shown)" || miss "LT_ACCESS_KEY (read -s LT_ACCESS_KEY && export LT_ACCESS_KEY)"
cli="${HYPEREXECUTE_CLI:-}"; [ -n "$cli" ] || { [ -x "$ROOT/hyperexecute/hyperexecute" ] && cli="$ROOT/hyperexecute/hyperexecute"; }
[ -n "$cli" ] || cli="$(command -v hyperexecute || true)"
if [ -n "$cli" ] && [ -x "$cli" ]; then ok "HyperExecute CLI: $cli ($("$cli" --version 2>/dev/null | tail -1))"
else miss "HyperExecute CLI, Way 4 only (download it, see README Way 4)"; fi
exit 0
