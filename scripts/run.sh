#!/usr/bin/env bash
# Starts an Espresso (Cucumber) build on TestMu AI.
# Usage:
#   scripts/run.sh --app lt://APP --suite lt://SUITE [options]
# Options (all optional):
#   --device "Pixel 8-14"      repeatable; default "Pixel 8-14"
#   --build  "My build name"   default "cucumber-regression-<time>"
#   --tags   "@smoke and not @Ignore"
#   --feature features/login.feature    repeatable
#   --name   "^Login"          scenario name regex
#   --plugins json,junit,html  default json,junit,html. --plugins "" sends none (report APIs then return 404)
#   --single true|false        singleRunnerInvocation, default false
#   --no-cucumber              send no cucumberOptions (use for the plain Espresso APK)
#   --dry-run                  only print the JSON payload; nothing is sent, no credentials needed
source "$(dirname "$0")/_lib.sh"
need jq

app=""; suite=""; build="cucumber-regression-$(ts)"; tags=""; name=""; plugins="json,junit,html"
single=false; dry=false; cuke=true; devices=(); features=()
while [ $# -gt 0 ]; do
  case "$1" in
    --app) app="$2"; shift 2;;            --suite) suite="$2"; shift 2;;
    --device) devices+=("$2"); shift 2;;  --build) build="$2"; shift 2;;
    --tags) tags="$2"; shift 2;;          --feature) features+=("$2"); shift 2;;
    --name) name="$2"; shift 2;;          --plugins) plugins="$2"; shift 2;;
    --single) single="$2"; shift 2;;      --dry-run) dry=true; shift;;
    --no-cucumber) cuke=false; shift;;
    -h|--help) sed -n '2,14p' "$0"; exit 0;;
    *) die "Unknown option: $1 (see --help)";;
  esac
done
[ -n "$app" ] && [ -n "$suite" ] || die "--app and --suite are required (lt://... ids from upload.sh)"
[ "$single" = true ] || [ "$single" = false ] || die "--single must be true or false"
[ ${#devices[@]} -gt 0 ] || devices=("Pixel 8-14")

dev_json=$(printf '%s\n' "${devices[@]}" | jq -R . | jq -s .)
feat_json=$( [ ${#features[@]} -gt 0 ] && printf '%s\n' "${features[@]}" | jq -R . | jq -s . || echo '[]')
plug_json=$(echo "$plugins" | tr ',' '\n' | sed '/^$/d' | jq -R . | jq -s .)

payload=$(jq -n --arg app "$app" --arg suite "$suite" --arg build "$build" \
  --argjson device "$dev_json" --argjson single "$single" --argjson cuke "$cuke" \
  --arg tags "$tags" --argjson features "$feat_json" --arg name "$name" --argjson plugins "$plug_json" '
  {app:$app, testSuite:$suite, device:$device, build:$build, singleRunnerInvocation:$single}
  + (if $cuke then {cucumberOptions: (
        (if ($plugins|length) > 0 then {plugins:$plugins} else {} end)
        + (if $tags != "" then {tags:$tags} else {} end)
        + (if ($features|length) > 0 then {features:$features} else {} end)
        + (if $name != "" then {name:$name} else {} end))} else {} end)')

if $dry; then echo "$payload"; exit 0; fi
require_creds
need curl
stamp=$(ts)
echo "$payload" > "$EVIDENCE/run_${stamp}_request.json"
out="$EVIDENCE/run_${stamp}_response.json"
code=$(lt_curl -X POST "https://mobile-api.lambdatest.com/framework/v1/espresso/build" \
  -H "Content-Type: application/json" --data "@$EVIDENCE/run_${stamp}_request.json" \
  -o "$out" -w '%{http_code}')
scrub "$out"
echo "HTTP $code  -> request: evidence/run_${stamp}_request.json  response: ${out#$ROOT/}"
cat "$out"; echo
build_id=$(jq -r '(.buildId // .build_id // .data.buildId // .data.build_id // empty) | if type == "array" then .[0] else . end | tostring' "$out" 2>/dev/null || true)
[ -n "$build_id" ] && echo "Build ID: $build_id   (next: scripts/report.sh --build $build_id, after the build ends)"
[ "$code" = "200" ] || exit 1
