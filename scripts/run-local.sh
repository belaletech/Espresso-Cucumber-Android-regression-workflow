#!/usr/bin/env bash
# Runs one test APK on a local emulator/device with adb and saves the raw output.
# Usage: scripts/run-local.sh cucumber4|cucumber7|espresso
# Device: uses $ANDROID_SERIAL if set, otherwise emulator-5554.
# Raw output: evidence/local/<suite>_<time>.txt
source "$(dirname "$0")/_lib.sh"
need adb
export ANDROID_SERIAL="${ANDROID_SERIAL:-emulator-5554}"
suite="${1:-}"
case "$suite" in
  cucumber4|cucumber7) apk="$ROOT/dist/$suite-tests.apk"; pkg="com.example.regdemo.$suite"
                       runner="io.cucumber.android.runner.CucumberAndroidJUnitRunner" ;;
  espresso)            apk="$ROOT/dist/espresso-plain-tests.apk"; pkg="com.example.regdemo.espresso"
                       runner="androidx.test.runner.AndroidJUnitRunner" ;;
  *) die "Usage: $0 cucumber4|cucumber7|espresso" ;;
esac
[ -f "$apk" ] || die "Missing $apk. Run scripts/build.sh first."
adb get-state >/dev/null 2>&1 || die "Device $ANDROID_SERIAL is not connected (check: adb devices)."

adb install -r -t "$ROOT/dist/app-debug.apk" >/dev/null
adb install -r -t "$apk" >/dev/null
mkdir -p "$EVIDENCE/local"
out="$EVIDENCE/local/${suite}_$(ts).txt"
{
  echo "# suite=$suite device=$ANDROID_SERIAL android=$(adb shell getprop ro.build.version.release | tr -d '\r') api=$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
  echo "# command: adb shell am instrument -w -r $pkg/$runner"
  adb shell am instrument -w -r "$pkg/$runner"
} > "$out" 2>&1 || true

# Each test reports a start (code 1) and an end: 0 = pass, -2 = assertion failure, -1 = error/crash, -3 = ignored.
python3 -I - "$out" "$suite" <<'PY'
import sys, re
text = open(sys.argv[1], encoding="utf-8", errors="replace").read()
blocks = re.split(r"(?=INSTRUMENTATION_STATUS: class=)", text)
results = []
cur = {}
for line in text.splitlines():
    m = re.match(r"INSTRUMENTATION_STATUS: (class|test)=(.*)", line)
    if m: cur[m.group(1)] = m.group(2).strip(); continue
    m = re.match(r"INSTRUMENTATION_STATUS_CODE: (-?\d+)", line)
    if m:
        code = int(m.group(1))
        if code != 1:
            results.append((code, cur.get("class", "?"), cur.get("test", "?")))
        continue
passed = [r for r in results if r[0] == 0]
failed = [r for r in results if r[0] in (-1, -2, -4)]
ignored = [r for r in results if r[0] == -3]
print(f"Suite: {sys.argv[2]}  total: {len(passed)+len(failed)}  passed: {len(passed)}  failed: {len(failed)}  ignored: {len(ignored)}")
for c, cls, t in failed:
    print(f"  FAILED ({'assertion' if c == -2 else 'error/crash'}): {cls} > {t}")
final = re.findall(r"^(OK \(.*\)|Tests run: .*|INSTRUMENTATION_CODE: .*|INSTRUMENTATION_RESULT: shortMsg=.*)$", text, re.M)
for f in final: print("  " + f)
PY
echo "Raw output: ${out#$ROOT/}"
