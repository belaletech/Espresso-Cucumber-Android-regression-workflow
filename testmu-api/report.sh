#!/usr/bin/env bash
# Downloads Cucumber reports from TestMu AI (only after the build/job has ENDED).
# Usage:
#   scripts/report.sh --build <buildId> [--test-id <testId>] [--assets]
#   scripts/report.sh --job   <jobId>   [--shard <shardId>]   [--assets]
#   scripts/report.sh --build <buildId> --list-tests      (lists test IDs in the build)
#   add --dry-run to only print the URL.
# Without --assets you get JUnit XML; with --assets a ZIP of JSON/XML/HTML reports.
# Files are saved in reports/testmu-api/.
source "$(dirname "$0")/../scripts/_lib.sh"
OUT="$REPORTS/testmu-api"; mkdir -p "$OUT"
need jq
BASE="https://mobile-api.lambdatest.com/mobile-automation/api/v1"
build=""; job=""; test_id=""; shard=""; assets=false; list=false; dry=false
while [ $# -gt 0 ]; do
  case "$1" in
    --build) build="$2"; shift 2;;   --job) job="$2"; shift 2;;
    --test-id) test_id="$2"; shift 2;; --shard) shard="$2"; shift 2;;
    --assets) assets=true; shift;;   --list-tests) list=true; shift;;
    --dry-run) dry=true; shift;;
    -h|--help) sed -n '2,10p' "$0"; exit 0;;
    *) die "Unknown option: $1 (see --help)";;
  esac
done
enc() { jq -rn --arg v "$1" '$v|@uri'; }
safe() { printf '%s' "$1" | tr -c 'A-Za-z0-9._-' '_'; }

if [ -n "$build" ] && [ -z "$job" ]; then
  [ -z "$shard" ] || die "--shard is only for --job (use --test-id with --build)"
  id="$build"; kind=build
  if $list; then
    url="$BASE/sessions?build_id=$(enc "$build")"; name="tests_build_$(safe "$build")"; ext=json
  else
    url="$BASE/framework/builds/$(enc "$build")/report/cucumber"; name="report_build_$(safe "$build")"
    [ -n "$test_id" ] && { q="?test_id=$(enc "$test_id")"; name+="_test_$(safe "$test_id")"; }
  fi
elif [ -n "$job" ] && [ -z "$build" ]; then
  [ -z "$test_id" ] || die "--test-id is only for --build (use --shard with --job)"
  $list && die "--list-tests is only for --build"
  id="$job"; kind=job
  url="$BASE/framework/jobs/$(enc "$job")/report/cucumber"; name="report_job_$(safe "$job")"
  [ -n "$shard" ] && { q="?shard=$(enc "$shard")"; name+="_shard_$(safe "$shard")"; }
else
  die "Give exactly one of --build <id> or --job <id> (see --help)"
fi
if ! $list; then
  if $assets; then url+="/assets"; ext=zip; name+="_assets"; else ext=xml; fi
  url+="${q:-}"
fi

if $dry; then echo "GET $url"; exit 0; fi
require_creds; need curl
out="$OUT/${name}_$(ts).$ext"
code=$(lt_curl "$url" -o "$out" -w '%{http_code}')
[ "$ext" = zip ] || scrub "$out"
echo "HTTP $code  GET $url"
echo "Saved: ${out#$ROOT/}"
case "$code" in
  200) ;;
  401) echo "401: username/access key wrong or missing.";;
  403) echo "403: the $kind has not ended yet. Wait and try again.";;
  404) echo "404: not found (no 'plugins' in the run, wrong id, or test_id/shard not in this $kind).";;
esac
if [ "$code" = 200 ] && [ "$ext" = xml ]; then
  python3 -I - "$out" <<'PY'
import sys, xml.etree.ElementTree as ET
try:
    root = ET.parse(sys.argv[1]).getroot()
except ET.ParseError:
    print("(response is not XML)"); sys.exit(0)
suites = [root] if root.tag == "testsuite" else root.iter("testsuite")
t = f = s = 0
for su in suites:
    t += int(su.get("tests", 0)); f += int(su.get("failures", 0)) + int(su.get("errors", 0)); s += int(su.get("skipped", 0))
print(f"Summary: tests={t} passed={t-f-s} failed={f} skipped={s}")
for tc in root.iter("testcase"):
    st = "FAIL" if tc.find("failure") is not None or tc.find("error") is not None else ("SKIP" if tc.find("skipped") is not None else "PASS")
    print(f"  {st}  {tc.get('name')}")
PY
fi
[ "$code" = 200 ] || exit 1
