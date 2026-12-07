#!/usr/bin/env bash
# Waits until TestMu AI builds have ended, then prints every test with its result and device.
# Usage: testmu-api/wait.sh <buildId> [<buildId>...]      (run.sh --wait calls this for you)
# Checks every 30 s, at most 60 min per build.
# Files: reports/testmu-api/build_<id>_summary.txt and build_<id>_sessions.json
# Exit code: 0 = every build passed, 1 = a build did not pass.
source "$(dirname "$0")/../scripts/_lib.sh"
need jq; need curl
[ $# -gt 0 ] || die "Usage: $0 <buildId> [<buildId>...]"
case "$1" in -h|--help) sed -n '2,6p' "$0"; exit 0;; esac
require_creds
OUT="$REPORTS/testmu-api"; mkdir -p "$OUT"
API="https://mobile-api.lambdatest.com/mobile-automation/api/v1"
rc=0
for build_id in "$@"; do
  [[ "$build_id" =~ ^[0-9]+$ ]] || die "Not a build ID: $build_id"
  end=$((SECONDS + 3600)); status=""
  while :; do
    bjson="$(lt_curl "$API/builds/$build_id" || true)"
    status="$(jq -r '.data.status_ind // empty' <<<"$bjson" 2>/dev/null || true)"
    echo "$(date +%H:%M:%S) build $build_id: ${status:-unknown}"
    case "$status" in queued|running|initiated|"") ;; *) break;; esac
    [ $SECONDS -lt $end ] || { echo "Stopped waiting after 60 minutes."; break; }
    sleep 30
  done
  summary="$OUT/build_${build_id}_summary.txt"
  sessions="$OUT/build_${build_id}_sessions.json"
  lt_curl "$API/sessions?build_id=$build_id&limit=100" \
    | jq '{data: [(.data // [])[] | del(.username, .user_id, .org_id)]}' > "$sessions"
  scrub "$sessions"
  {
    echo "build_id: $build_id"
    echo "build_name: $(jq -r '.data.name // "unknown"' <<<"$bjson" 2>/dev/null)"
    echo "status: ${status:-unknown}"
    jq -r '"tests: \(.data|length)  passed: \([.data[]|select(.status_ind=="passed")]|length)  failed: \([.data[]|select(.status_ind=="failed")]|length)  other: \([.data[]|select(.status_ind!="passed" and .status_ind!="failed")]|length)"' "$sessions"
    jq -r '.data[] | "  \(.status_ind)\t\(.name)\t\(.device) \(.version)\t\(.test_id)\(if (.remark // "") != "" then "\tremark: " + .remark else "" end)"' "$sessions"
  } | tee "$summary"
  echo "Summary: ${summary#$ROOT/}"
  [ "$status" = passed ] || rc=1
done
exit $rc
