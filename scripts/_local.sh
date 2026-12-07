#!/usr/bin/env bash
# Runs a test APK on a local Android emulator or phone with adb. Used by
# local-emulator/run.sh (KIND=emulator) and local-device/run.sh (KIND=device).
# Options:
#   --app FILE      app APK            (default APP_APK from config.env)
#   --test FILE     test APK           (default TEST_APK from config.env)
#   --type cucumber|espresso           (default SUITE_TYPE from config.env)
#   --tags "EXPR"   Cucumber tag filter, e.g. "@smoke and not @Ignore" (default TAGS)
#   --class NAME    plain Espresso only: run one class (or Class#method). Repeat for more.
#   --serial ID     which device to use, when more than one is connected (see: adb devices)
#   --yes           do not ask before installing (physical phones only)
# Output: reports/<way>/<test-apk>_<time>.txt (raw) and ..._summary.txt
# Exit code: 0 = all tests passed; 1 = a test failed, 0 tests ran or the run crashed; 2 = setup error.
source "$(dirname "${BASH_SOURCE[0]}")/_lib.sh"
KIND="${KIND:?KIND must be emulator or device}"
WAY="local-$KIND"
need adb; need python3
load_config

app="${APP_APK:-}"; test_apk="${TEST_APK:-}"; type="${SUITE_TYPE:-cucumber}"; tags="${TAGS:-}"
serial=""; yes=false; classes=()
while [ $# -gt 0 ]; do
  case "$1" in
    --app) app="$2"; shift 2;;        --test) test_apk="$2"; shift 2;;
    --type) type="$2"; shift 2;;      --tags) tags="$2"; shift 2;;
    --class) classes+=("$2"); shift 2;;
    --serial) serial="$2"; shift 2;;  --yes) yes=true; shift;;
    -h|--help) sed -n '2,14p' "${BASH_SOURCE[0]}"; exit 0;;
    *) die "Unknown option: $1 (see --help)";;
  esac
done
app="$(abs_path "$app")"; test_apk="$(abs_path "$test_apk")"
[ -f "$app" ] || die "App APK not found: '$app'. Build the demo (scripts/build.sh) or set APP_APK in config.env."
[ -f "$test_apk" ] || die "Test APK not found: '$test_apk'. Build the demo (scripts/build.sh) or set TEST_APK in config.env."
case "$type" in cucumber|espresso) ;; *) die "SUITE_TYPE/--type must be cucumber or espresso (got '$type')";; esac

# 1. Read package and runner from the APKs (nothing is hard-coded).
info="$(python3 -I "$ROOT/scripts/apkinfo.py" "$test_apk")" || die "Could not read $test_apk"
pkg="$(sed -n 's/^package=//p' <<<"$info")"
runner="$(sed -n 's/^instrumentation=//p' <<<"$info")"
target="$(sed -n 's/^targetPackage=//p' <<<"$info")"
app_pkg="$(python3 -I "$ROOT/scripts/apkinfo.py" "$app" | sed -n 's/^package=//p')"
[ -n "$runner" ] || die "$(basename "$test_apk") has no test runner (<instrumentation>). Is it a test APK? Build it with assembleDebugAndroidTest."
[ "$target" = "$app_pkg" ] || echo "WARNING: the test APK tests '$target', but the app APK is '$app_pkg'."
detected="$( [ "$(sed -n 's/^cucumber=//p' <<<"$info")" = yes ] && echo cucumber || echo espresso)"
if [ "$detected" != "$type" ]; then
  echo "NOTE: $(basename "$test_apk") is a $detected test APK, but SUITE_TYPE/--type said $type. Using $detected."
  type="$detected"
fi
case "$type" in
  cucumber) [ ${#classes[@]} -eq 0 ] || die "--class is only for plain Espresso suites. Use --tags for Cucumber.";;
  espresso) [ -z "$tags" ] || die "--tags/TAGS is only for Cucumber suites. Use --class for plain Espresso (or leave TAGS empty).";;
esac

# 2. Pick the device.
is_emulator() { [ "$(adb -s "$1" shell getprop ro.kernel.qemu 2>/dev/null | tr -d '\r')" = "1" ] \
             || [ "$(adb -s "$1" shell getprop ro.boot.qemu 2>/dev/null | tr -d '\r')" = "1" ]; }
mine=(); others=()
while read -r s state _; do
  [ -n "$s" ] || continue
  case "$state" in
    device) if is_emulator "$s"; then [ "$KIND" = emulator ] && mine+=("$s") || others+=("$s");
            else [ "$KIND" = device ] && mine+=("$s") || others+=("$s"); fi;;
    unauthorized) echo "NOTE: $s is unauthorized. Unlock the phone and tap 'Allow' on the USB debugging prompt.";;
    offline) echo "NOTE: $s is offline. Unplug it and plug it in again, or restart the emulator.";;
  esac
done < <(adb devices | tail -n +2)
label=$([ "$KIND" = emulator ] && echo "emulator" || echo "physical phone")
if [ -n "$serial" ]; then
  printf '%s\n' "${mine[@]:-}" | grep -qxF -- "$serial" \
    || die "'$serial' is not a connected $label. $([ "$KIND" = emulator ] && echo 'For a phone use local-device/run.sh.' || echo 'For an emulator use local-emulator/run.sh.') Check: adb devices"
elif [ ${#mine[@]} -eq 1 ]; then
  serial="${mine[0]}"
elif [ ${#mine[@]} -eq 0 ]; then
  die "No $label connected. $([ "$KIND" = emulator ] && echo 'Start one in Android Studio > Device Manager.' || echo 'Connect a phone by USB with USB debugging on.') Check: adb devices"
else
  die "More than one $label is connected: ${mine[*]}. Choose one with --serial <id>."
fi
export ANDROID_SERIAL="$serial"
model="$(adb shell getprop ro.product.model | tr -d '\r')"
android="$(adb shell getprop ro.build.version.release | tr -d '\r')"
api="$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
echo "Device: $serial ($model, Android $android, API $api)"
echo "Test APK: $(basename "$test_apk")  package=$pkg  runner=$runner"

if [ "$KIND" = device ] && ! $yes; then
  read -r -p "Install $(basename "$app") and $(basename "$test_apk") on $model ($serial)? [y/N] " ok
  [[ "$ok" =~ ^[Yy]$ ]] || die "Stopped. Nothing was installed."
fi

# 3. Install. Never uninstall or clear data: only explain.
install() {
  local apk="$1" p="$2" out
  if ! out="$(adb install -r -t "$apk" 2>&1)" || ! grep -q '^Success' <<<"$out"; then
    echo "$out" >&2
    if grep -q 'INSTALL_FAILED_UPDATE_INCOMPATIBLE' <<<"$out"; then
      echo "" >&2
      echo "The device already has '$p' signed with a different key, so Android will not update it." >&2
      echo "This script never uninstalls apps, because that deletes the app's data." >&2
      echo "If that is OK for you, remove it yourself and run again:  adb -s $serial uninstall $p" >&2
    fi
    die "Could not install $(basename "$apk")."
  fi
}
install "$app" "$app_pkg"
install "$test_apk" "$pkg"

# 4. Run.
q() { printf "'%s'" "$(printf '%s' "$1" | sed "s/'/'\\\\''/g")"; }
extra=""
[ -n "$tags" ] && extra+=" -e tags $(q "$tags")"
if [ ${#classes[@]} -gt 0 ]; then extra+=" -e class $(q "$(IFS=,; echo "${classes[*]}")")"; fi
name="$(basename "$test_apk" .apk)"
out_dir="$REPORTS/$WAY"; mkdir -p "$out_dir"
stamp="$(ts)"; out="$out_dir/${name}_${stamp}.txt"; summary="$out_dir/${name}_${stamp}_summary.txt"
cmd="am instrument -w -r$extra $pkg/$runner"
{
  echo "# way=$WAY device=$serial model=$model android=$android api=$api"
  echo "# app=$(basename "$app") test=$(basename "$test_apk") type=$type tags=${tags:-<none>} class=${classes[*]:-<none>}"
  echo "# command: adb shell $cmd"
  adb shell "$cmd"
} > "$out" 2>&1 || true

# 5. Summary. Each test reports a start (code 1) and an end: 0 = pass, -2 = assertion failure,
#    -1 = error/crash, -3 = ignored, -4 = assumption failure.
set +e
python3 -I - "$out" "$summary" <<'PY'
import re, sys
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
results, cur = [], {}
for line in text.splitlines():
    m = re.match(r"INSTRUMENTATION_STATUS: (class|test)=(.*)", line)
    if m: cur[m.group(1)] = m.group(2).strip(); continue
    m = re.match(r"INSTRUMENTATION_STATUS_CODE: (-?\d+)", line)
    if m and int(m.group(1)) != 1:
        results.append((int(m.group(1)), cur.get("class", "?"), cur.get("test", "?")))
passed = [r for r in results if r[0] == 0]
failed = [r for r in results if r[0] in (-1, -2, -4)]
ignored = [r for r in results if r[0] == -3]
lines = [l for l in text.splitlines() if l.startswith("#")][:3]
lines.append(f"total: {len(passed) + len(failed)}  passed: {len(passed)}  failed: {len(failed)}  ignored: {len(ignored)}")
for c, cls, t in failed:
    lines.append(f"FAILED ({'assertion' if c == -2 else 'error'}): {cls} > {t}")
for c, cls, t in passed:
    lines.append(f"passed: {cls} > {t}")
problems = []
if re.search(r"does not have a signature matching the target", text):
    problems.append("The app APK and the test APK are signed with different keys. Build (or sign) both with the same key.")
m = re.search(r"INSTRUMENTATION_RESULT: shortMsg=(.*)", text)
if m: problems.append("The run crashed: " + m.group(1).strip())
m = re.search(r"Duplicate scenario name '.*' in feature '.*'", text)
if m:
    problems.append(m.group(0) + ". cucumber-android 4.x does not allow two scenarios with the same name in one feature.")
if "Not a file or directory: /" in text and re.search(r"# app=.* tags=\S+ \S", text):
    problems.append("cucumber-android 4.x cannot take spaces in tags on a local run. "
                    "Use the 4.x form with '--' between filters, e.g. '@smoke--~@Ignore' (7.x accepts '@smoke and not @Ignore').")
if "Unable to find instrumentation info" in text:
    problems.append("The test APK is not installed or its runner is wrong.")
if len(passed) + len(failed) == 0:
    problems.append("0 tests ran. Check the tag/class filter and the feature files.")
lines += ["PROBLEM: " + p for p in problems]
open(sys.argv[2], "w").write("\n".join(lines) + "\n")
print("\n".join(lines))
sys.exit(1 if failed or problems else 0)
PY
rc=$?
echo "Raw output: ${out#$ROOT/}"
echo "Summary:    ${summary#$ROOT/}"
exit $rc
