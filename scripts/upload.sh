#!/usr/bin/env bash
# Uploads an APK (the app OR a test suite) to TestMu AI.
# Usage: scripts/upload.sh <path-to-apk> [label]
#   e.g. scripts/upload.sh dist/app-debug.apk app
#        scripts/upload.sh dist/cucumber7-tests.apk cucumber7
# Prints the lt://... id you pass to run.sh. Response saved in evidence/.
source "$(dirname "$0")/_lib.sh"
need curl; need jq
apk="${1:-}"; label="${2:-$(basename "${1:-x}" .apk)}"
[ -n "$apk" ] && [ -f "$apk" ] || die "Usage: $0 <path-to-apk> [label]  (file not found: '${apk}')"
require_creds

out="$EVIDENCE/upload_${label}_$(ts).json"
code=$(lt_curl -X POST "https://manual-api.lambdatest.com/app/uploadFramework" \
  -F "appFile=@${apk}" -F "type=espresso-android" \
  -o "$out" -w '%{http_code}')
scrub "$out"
echo "HTTP $code  -> ${out#$ROOT/}"
app_url=$(jq -r '.app_url // .app_id // empty' "$out" 2>/dev/null || true)
if [ "$code" = "200" ] && [ -n "$app_url" ]; then
  mkdir -p "$EVIDENCE/ids"; echo "$app_url" > "$EVIDENCE/ids/$label.txt"
  echo "id: $app_url   (also saved to evidence/ids/$label.txt)"
else
  echo "Upload did not return an app_url or app_id. Response:"; cat "$out"; echo; exit 1
fi
