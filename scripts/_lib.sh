#!/usr/bin/env bash
# Shared helpers. Sourced by the other scripts; not run directly.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EVIDENCE="$ROOT/evidence"
mkdir -p "$EVIDENCE"

ts() { date -u +%Y%m%dT%H%M%SZ; }
die() { echo "ERROR: $*" >&2; exit 2; }
need() { command -v "$1" >/dev/null 2>&1 || die "'$1' is required but not installed."; }

# Fails unless LT_USERNAME and LT_ACCESS_KEY are set. Never prints their values.
require_creds() {
  [ -n "${LT_USERNAME:-}" ]   || die "LT_USERNAME is not set. Run: export LT_USERNAME=..."
  [ -n "${LT_ACCESS_KEY:-}" ] || die "LT_ACCESS_KEY is not set. Run: export LT_ACCESS_KEY=..."
}

# curl with Basic auth. The credentials go to curl on stdin as a config line,
# so they never appear in the command line, process list, logs or evidence files.
lt_curl() {
  local u="${LT_USERNAME//\\/\\\\}"; u="${u//\"/\\\"}"
  local k="${LT_ACCESS_KEY//\\/\\\\}"; k="${k//\"/\\\"}"
  printf 'user = "%s:%s"\n' "$u" "$k" | curl --silent --show-error --location --config - "$@"
}

# Last-resort guard: remove the access key from a saved file if a server ever echoed it.
scrub() {
  local f="$1"
  [ -f "$f" ] || return 0
  [ -n "${LT_ACCESS_KEY:-}" ] || return 0
  if grep -qF -- "$LT_ACCESS_KEY" "$f" 2>/dev/null; then
    python3 -I - "$f" <<'PY'
import os, sys
p = sys.argv[1]; key = os.environ["LT_ACCESS_KEY"].encode()
data = open(p, "rb").read().replace(key, b"***REDACTED***")
open(p, "wb").write(data)
PY
  fi
}
