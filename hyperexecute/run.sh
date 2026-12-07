#!/usr/bin/env bash
# Way 4: runs the tests as a HyperExecute job on TestMu AI.
# Usage: hyperexecute/run.sh [options]
#   --template autosplit|tag-shards|class-shards   a YAML from hyperexecute/templates/ (default: autosplit)
#   --yaml FILE          your own YAML instead of a template (placeholders like __DEVICES__ are filled in too)
#   --app FILE --test FILE   APKs (default APP_APK / TEST_APK from config.env)
#   --type cucumber|espresso (default SUITE_TYPE)   --tags "EXPR" (default TAGS)
#   --devices "A,B"      (default DEVICES)          --concurrency N (default CONCURRENCY)
#   --build "name"       job/build name             --dry-run   only print the final YAML
# Only the YAML and the 2 APKs are copied to a temp folder OUTSIDE this repo, and the CLI runs there,
# so no other project file is uploaded. The CLI reads LT_USERNAME and LT_ACCESS_KEY from the environment.
# Output: reports/hyperexecute/<time>/ (cli-output.txt, summary.txt, downloaded report and artifacts)
source "$(dirname "$0")/../scripts/_lib.sh"
need python3
load_config
HE_DIR="$ROOT/hyperexecute"

template="autosplit"; yaml=""; app="${APP_APK:-}"; test_apk="${TEST_APK:-}"; type="${SUITE_TYPE:-cucumber}"
tags="${TAGS:-}"; devices="${DEVICES:-Pixel 8-14}"; conc="${CONCURRENCY:-1}"; build="hyperexecute-$(ts)"; dry=false
while [ $# -gt 0 ]; do
  case "$1" in
    --template) template="$2"; shift 2;;  --yaml) yaml="$2"; shift 2;;
    --app) app="$2"; shift 2;;            --test) test_apk="$2"; shift 2;;
    --type) type="$2"; shift 2;;          --tags) tags="$2"; shift 2;;
    --devices) devices="$2"; shift 2;;    --concurrency) conc="$2"; shift 2;;
    --build) build="$2"; shift 2;;        --dry-run) dry=true; shift;;
    -h|--help) sed -n '2,13p' "$0"; exit 0;;
    *) die "Unknown option: $1 (see --help)";;
  esac
done
[ -n "$yaml" ] || yaml="$HE_DIR/templates/$template.yaml"
[ -f "$yaml" ] || die "YAML not found: $yaml (templates: autosplit, tag-shards, class-shards)"
case "$type" in cucumber|espresso) ;; *) die "--type must be cucumber or espresso";; esac
[[ "$conc" =~ ^[0-9]+$ ]] || die "--concurrency must be a number"

# Fill in the placeholders of the YAML.
rendered="$(python3 -I - "$yaml" "$type" "$tags" "$devices" "$conc" "$build" <<'PY'
import json, re, sys
path, typ, tags, devices, conc, build = sys.argv[1:]
text = open(path).read()
devs = [d.strip() for d in devices.split(",") if d.strip()]
text = text.replace("__CONCURRENCY__", conc).replace("__BUILD_NAME__", build.replace('"', "'"))
text = text.replace("__DEVICES__", json.dumps(devs))
def cuke(m):
    ind = m.group(1)
    if typ != "cucumber":
        return ""
    lines = [ind + "cucumberOptions:"]
    if tags:
        lines.append(ind + "  tags: " + json.dumps(tags))
    lines.append(ind + '  plugins: ["json", "junit", "html"]')
    return "\n".join(lines)
text = re.sub(r"^([ \t]*)__CUCUMBER_OPTIONS__[ \t]*$", cuke, text, flags=re.M)
left = sorted(set(re.findall(r"__[A-Z_]+__", "\n".join(l for l in text.splitlines() if not l.lstrip().startswith("#")))))
if left:
    sys.exit("Unknown placeholders in YAML: " + ", ".join(left))
print(text, end="")
PY
)" || die "Could not prepare the YAML."
if $dry; then echo "$rendered"; exit 0; fi

app="$(abs_path "$app")"; test_apk="$(abs_path "$test_apk")"
[ -f "$app" ] || die "App APK not found: $app"
[ -f "$test_apk" ] || die "Test APK not found: $test_apk"
require_creds
export LT_USERNAME LT_ACCESS_KEY
cli="${HYPEREXECUTE_CLI:-}"
[ -n "$cli" ] || { [ -x "$HE_DIR/hyperexecute" ] && cli="$HE_DIR/hyperexecute"; }
[ -n "$cli" ] || cli="$(command -v hyperexecute || true)"
[ -n "$cli" ] && [ -x "$cli" ] || die "HyperExecute CLI not found. Download it to hyperexecute/hyperexecute (see README, Way 4)."

work="$(mktemp -d "${TMPDIR:-/tmp}/hyperexecute-run.XXXXXX")"
case "$work" in "$ROOT"/*) die "Temp folder is inside the repo: $work";; esac
printf '%s\n' "$rendered" > "$work/hyperexecute.yaml"
cp "$app" "$work/app.apk"; cp "$test_apk" "$work/tests.apk"
out_dir="$REPORTS/hyperexecute/$(ts)_$$"; mkdir -p "$out_dir"
cp "$work/hyperexecute.yaml" "$out_dir/hyperexecute.yaml"
echo "Temp folder: $work (only hyperexecute.yaml, app.apk, tests.apk)"
echo "Running the HyperExecute CLI. This can take some minutes..."

# Run the CLI. Its output is shown and saved with the username and access key removed.
set +e
( cd "$work" && "$cli" --config hyperexecute.yaml --verbose --download-artifacts --download-report ) 2>&1 \
  | python3 -I -u -c '
import os, sys
secrets = [os.environ.get(v, "") for v in ("LT_ACCESS_KEY", "LT_USERNAME")]
spin = tuple("⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏")
for line in sys.stdin:
    for s, n in zip(secrets, ("<LT_ACCESS_KEY>", "<LT_USERNAME>")):
        if len(s) >= 3: line = line.replace(s, n)
    if line.strip().startswith(spin) or not line.strip(): continue
    sys.stdout.write(line)' | tee "$out_dir/cli-output.txt"
rc=${PIPESTATUS[0]}
set -e

# Keep everything the CLI downloaded or wrote (reports, artifacts, its log), but not the APKs.
( cd "$work" && find . -type f ! -name app.apk ! -name tests.apk ! -name hyperexecute.yaml ! -name azcopy -print0 ) \
  | while IFS= read -r -d '' f; do mkdir -p "$out_dir/$(dirname "$f")"; cp "$work/$f" "$out_dir/$f"; done
find "$out_dir" -type f \( -name '*.log' -o -name '*.txt' -o -name '*.json' -o -name '*.xml' -o -name '*.html' -o -name '*.yaml' \) \
  | while IFS= read -r f; do scrub "$f"; done
rm -rf "$work"

python3 -I - "$out_dir/cli-output.txt" "$rc" "$out_dir" > "$out_dir/summary.txt" <<'PY'
import glob, re, sys, xml.etree.ElementTree as ET
t = open(sys.argv[1], encoding="utf-8", errors="replace").read()
job = re.findall(r"Job ID: (\S+)", t)
tasks = sorted(set(re.findall(r"Task id: (\S+)", t)))
st = re.findall(r"^\s*Status:\s+(\w+)", t, re.M) or re.findall(r"Job \S+ has\s+(\w+)", t)
print("job_id:", job[0] if job else "not found")
print("shard_ids (task ids):", ", ".join(tasks) or "not found")
print("job_status:", st[-1] if st else "unknown", " cli_exit_code:", sys.argv[2])
reports = glob.glob(sys.argv[3] + "/reports/*/report.xml")
if reports:
    shards = {}
    for suite in ET.parse(reports[0]).getroot().iter("testsuite"):
        props = {k: v for p in suite.iter("property") for k, v in p.attrib.items()}
        sh = props.get("shard_id", "?"); dev = f'{props.get("devicename", "?")} {props.get("version", "")}'.strip()
        for tc in suite.iter("testcase"):
            shards.setdefault(sh, []).append((tc.get("result", "?"), f'{suite.get("name")} > {tc.get("name")}', dev))
    total = sum(len(v) for v in shards.values())
    passed = sum(1 for v in shards.values() for r, _, _ in v if r == "passed")
    print(f"tests in HyperExecute report: {total}  passed: {passed}  not passed: {total - passed}")
    for sh, tcs in shards.items():
        print(f"  shard {sh}: {len(tcs)} tests")
        for r, n, d in tcs: print(f"    {r}\t{n}\t{d}")
else:
    print("tests in HyperExecute report: no report.xml downloaded")
    tests = re.findall(r"^\s*([✔✖✘x])\s+\[\d+\]\s+(.*?)(?:\s+\(\S+\))?\s*$", t, re.M)
    print(f"tests in CLI output: {len(tests)}")
    for s, n in tests: print(f"  {'passed' if s=='✔' else 'FAILED'}  {n}")
for line in t.splitlines():
    if re.search(r"(?i)\berror\b|invalid yaml|no tests matched", line): print("  log:", line.strip()[:300])
PY
cat "$out_dir/summary.txt"
echo "Files: ${out_dir#$ROOT/}/"
echo "Cucumber XML/ZIP by API: testmu-api/report.sh --job <job_id> [--shard <shard_id>] [--assets]"
exit "$rc"
