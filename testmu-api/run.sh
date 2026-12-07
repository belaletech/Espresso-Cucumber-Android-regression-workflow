#!/usr/bin/env bash
# Way 3: starts an Espresso (Cucumber or plain) build on TestMu AI real devices, by REST API.
# Usage:
#   testmu-api/run.sh [options]
# Options (all optional; defaults come from config.env and from upload.sh):
#   --app lt://APP...          default: reports/testmu-api/ids/app.txt
#   --suite lt://APP...        default: reports/testmu-api/ids/suite.txt
#   --device "Pixel 8-14"      repeat for more devices; default DEVICES from config.env
#   --build "My build"         build name; default "regression-<time>"
#   --tags "@smoke and not @Ignore"     Cucumber tag filter; default TAGS from config.env
#   --feature features/login.feature    repeat for more
#   --name "^Login"            scenario name regex
#   --plugins json,junit,html  default json,junit,html. --plugins "" sends none (report APIs then return 404)
#   --single true|false        singleRunnerInvocation, default false
#   --class com.x.MyTest       plain Espresso only: run only this class. Repeat for more.
#   --no-cucumber              send no cucumberOptions (automatic when SUITE_TYPE=espresso)
#   --virtual                  run on a TestMu AI emulator ("isVirtualDevice": true; device name like "Pixel 8-14.0")
#   --raw-body FILE            send this JSON file exactly as it is (for wrong-input tests). Other options are ignored.
#   --wait                     wait until the build ends, then print every test with its result
#   --dry-run                  only print the JSON body; nothing is sent
# Files: reports/testmu-api/run_<time>_request.json, _response.json, build_<id>_summary.txt
source "$(dirname "$0")/../scripts/_lib.sh"
need jq
load_config
OUT="$REPORTS/testmu-api"; IDS="$OUT/ids"

app=""; suite=""; build="regression-$(ts)"; tags="${TAGS:-}"; name=""; plugins="json,junit,html"
single=false; dry=false; wait=false; virtual=false; raw=""
cuke=true; [ "${SUITE_TYPE:-cucumber}" = espresso ] && cuke=false
devices=(); features=(); classes=()
while [ $# -gt 0 ]; do
  case "$1" in
    --app) app="$2"; shift 2;;            --suite) suite="$2"; shift 2;;
    --device) devices+=("$2"); shift 2;;  --build) build="$2"; shift 2;;
    --tags) tags="$2"; shift 2;;          --feature) features+=("$2"); shift 2;;
    --name) name="$2"; shift 2;;          --plugins) plugins="$2"; shift 2;;
    --single) single="$2"; shift 2;;      --class) classes+=("$2"); shift 2;;
    --no-cucumber) cuke=false; shift;;    --virtual) virtual=true; shift;;
    --raw-body) raw="$2"; shift 2;;       --wait) wait=true; shift;;
    --dry-run) dry=true; shift;;
    -h|--help) sed -n '2,22p' "$0"; exit 0;;
    *) die "Unknown option: $1 (see --help)";;
  esac
done

if [ -n "$raw" ]; then
  [ -f "$raw" ] || die "--raw-body file not found: $raw"
  payload="$(cat "$raw")"
else
  [ -n "$app" ] || { [ -f "$IDS/app.txt" ] && app="$(cat "$IDS/app.txt")"; }
  [ -n "$suite" ] || { [ -f "$IDS/suite.txt" ] && suite="$(cat "$IDS/suite.txt")"; }
  [ -n "$app" ] && [ -n "$suite" ] || die "No app/suite id. Run testmu-api/upload.sh first, or pass --app and --suite."
  [ "$single" = true ] || [ "$single" = false ] || die "--single must be true or false"
  if [ ${#devices[@]} -eq 0 ]; then IFS=',' read -r -a devices <<<"${DEVICES:-Pixel 8-14}"; fi
  dev_json=$(printf '%s\n' "${devices[@]}" | sed 's/^ *//; s/ *$//' | jq -R . | jq -s .)
  feat_json=$( [ ${#features[@]} -gt 0 ] && printf '%s\n' "${features[@]}" | jq -R . | jq -s . || echo '[]')
  class_json=$( [ ${#classes[@]} -gt 0 ] && printf '%s\n' "${classes[@]}" | jq -R . | jq -s . || echo '[]')
  plug_json=$(echo "$plugins" | tr ',' '\n' | sed '/^$/d' | jq -R . | jq -s .)
  payload=$(jq -n --arg app "$app" --arg suite "$suite" --arg build "$build" \
    --argjson device "$dev_json" --argjson single "$single" --argjson cuke "$cuke" --argjson virtual "$virtual" \
    --arg tags "$tags" --argjson features "$feat_json" --arg name "$name" --argjson plugins "$plug_json" \
    --argjson classes "$class_json" '
    {app:$app, testSuite:$suite, device:$device, build:$build, singleRunnerInvocation:$single}
    + (if $virtual then {isVirtualDevice:true} else {} end)
    + (if ($classes|length) > 0 then {class:$classes} else {} end)
    + (if $cuke then {cucumberOptions: (
          (if ($plugins|length) > 0 then {plugins:$plugins} else {} end)
          + (if $tags != "" then {tags:$tags} else {} end)
          + (if ($features|length) > 0 then {features:$features} else {} end)
          + (if $name != "" then {name:$name} else {} end))} else {} end)')
fi

if $dry; then echo "$payload"; exit 0; fi
require_creds
need curl
mkdir -p "$OUT"
stamp=$(ts)
req="$OUT/run_${stamp}_request.json"; out="$OUT/run_${stamp}_response.json"
printf '%s\n' "$payload" > "$req"
code=$(lt_curl -X POST "https://mobile-api.lambdatest.com/framework/v1/espresso/build" \
  -H "Content-Type: application/json" --data-binary "@$req" -o "$out" -w '%{http_code}')
scrub "$out"
echo "HTTP $code  -> request: ${req#$ROOT/}  response: ${out#$ROOT/}"
cat "$out"; echo
build_id=$(jq -r '(.buildId // .build_id // .data.buildId // .data.build_id // empty) | if type == "array" then .[0] else . end | tostring' "$out" 2>/dev/null || true)
[ "$code" = "200" ] && [ -n "$build_id" ] || exit 1
echo "Build ID: $build_id"
$wait || { echo "Next: testmu-api/run.sh can wait with --wait; reports: testmu-api/report.sh --build $build_id (after the build ends)"; exit 0; }

# --wait: check every 30 s (at most 60 min) until the build has ended.
end=$((SECONDS + 3600)); status=""
while :; do
  bjson="$(lt_curl "https://mobile-api.lambdatest.com/mobile-automation/api/v1/builds/$build_id" || true)"
  status="$(jq -r '.data.status_ind // empty' <<<"$bjson" 2>/dev/null || true)"
  echo "$(date +%H:%M:%S) build $build_id: ${status:-unknown}"
  case "$status" in queued|running|initiated|"") ;; *) break;; esac
  [ $SECONDS -lt $end ] || { echo "Stopped waiting after 60 minutes."; break; }
  sleep 30
done
summary="$OUT/build_${build_id}_summary.txt"
sessions="$OUT/build_${build_id}_sessions.json"
lt_curl "https://mobile-api.lambdatest.com/mobile-automation/api/v1/sessions?build_id=$build_id&limit=100" \
  | jq '{data: [(.data // [])[] | del(.username, .user_id, .org_id)]}' > "$sessions"
scrub "$sessions"
{
  echo "build_id: $build_id"
  echo "status: ${status:-unknown}"
  jq -r '"tests: \(.data|length)  passed: \([.data[]|select(.status_ind=="passed")]|length)  failed: \([.data[]|select(.status_ind=="failed")]|length)  other: \([.data[]|select(.status_ind!="passed" and .status_ind!="failed")]|length)"' "$sessions"
  jq -r '.data[] | "  \(.status_ind)\t\(.name)\t\(.device) \(.version)\t\(.test_id)\(if (.remark // "") != "" then "\tremark: " + .remark else "" end)"' "$sessions"
} | tee "$summary"
echo "Summary: ${summary#$ROOT/}"
