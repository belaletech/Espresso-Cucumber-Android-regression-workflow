#!/usr/bin/env bash
# Uploads an APK (the app OR a test suite) to TestMu AI.
# Usage: testmu-api/upload.sh                      uploads APP_APK as "app" and TEST_APK as "suite" (config.env)
#        testmu-api/upload.sh <path-to-apk> [label]
#   e.g. testmu-api/upload.sh dist/cucumber7-tests.apk cucumber7
# Prints the lt://APP... id and saves it in reports/testmu-api/ids/<label>.txt (run.sh reads app.txt and suite.txt).
source "$(dirname "$0")/../scripts/_lib.sh"
need curl; need jq
if [ $# -eq 0 ]; then
  load_config
  "$0" "$(abs_path "$APP_APK")" app && exec "$0" "$(abs_path "$TEST_APK")" suite
fi
apk="${1:-}"; label="${2:-$(basename "${1:-x}" .apk)}"
[ -n "$apk" ] && [ -f "$apk" ] || die "Usage: $0 [<path-to-apk> [label]]  (file not found: '${apk}')"
require_creds
OUT="$REPORTS/testmu-api"; mkdir -p "$OUT/ids"
out="$OUT/upload_${label}_$(ts).json"
code=$(lt_curl -X POST "https://manual-api.lambdatest.com/app/uploadFramework" \
  -F "appFile=@${apk}" -F "type=espresso-android" \
  -o "$out" -w '%{http_code}')
scrub "$out"
echo "HTTP $code  -> ${out#$ROOT/}"
app_url=$(jq -r '.app_url // .app_id // empty' "$out" 2>/dev/null || true)
if [ "$code" = "200" ] && [ -n "$app_url" ]; then
  echo "$app_url" > "$OUT/ids/$label.txt"
  echo "id: $app_url   (saved to reports/testmu-api/ids/$label.txt)"
else
  echo "Upload did not return an app_url or app_id. Response:"; cat "$out"; echo; exit 1
fi
