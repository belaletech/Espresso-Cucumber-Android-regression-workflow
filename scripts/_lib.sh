#!/usr/bin/env bash
# Shared helpers. Sourced by the other scripts; not run directly.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPORTS="$ROOT/reports"
mkdir -p "$REPORTS"

ts() { date -u +%Y%m%dT%H%M%SZ; }
die() { echo "ERROR: $*" >&2; exit 2; }
need() { command -v "$1" >/dev/null 2>&1 || die "'$1' is required but not installed. Run scripts/check-setup.sh"; }

# Reads config.env (or config.example.env if there is no config.env).
# Only plain KEY=VALUE lines are read; nothing in the file is run as code.
# Values already set in the environment win, so "TAGS=@smoke local-emulator/run.sh" works.
load_config() {
  local f="$ROOT/config.env"
  [ -f "$f" ] || f="$ROOT/config.example.env"
  [ -f "$f" ] || return 0
  CONFIG_FILE="${f#$ROOT/}"
  local line key val
  while IFS= read -r line || [ -n "$line" ]; do
    [[ "$line" =~ ^[[:space:]]*([A-Z_][A-Z0-9_]*)=(.*)$ ]] || continue
    key="${BASH_REMATCH[1]}"; val="${BASH_REMATCH[2]}"
    val="${val%%[[:space:]]#*}"                         # drop a trailing " # comment"
    val="${val#"${val%%[![:space:]]*}"}"; val="${val%"${val##*[![:space:]]}"}"
    if [[ "$val" =~ ^\"(.*)\"$ ]] || [[ "$val" =~ ^\'(.*)\'$ ]]; then val="${BASH_REMATCH[1]}"; fi
    case "$key" in
      LT_USERNAME|LT_ACCESS_KEY) die "$CONFIG_FILE must not contain $key. Set it in your terminal instead (see README).";;
    esac
    [ -n "${!key+x}" ] || printf -v "$key" '%s' "$val"
  done < "$f"
}

# Turns a path from config.env into an absolute path (config paths are relative to the repo folder).
abs_path() { case "$1" in /*) echo "$1";; "") echo "";; *) echo "$ROOT/$1";; esac; }

# Fails unless LT_USERNAME and LT_ACCESS_KEY are set. Never prints their values.
require_creds() {
  [ -n "${LT_USERNAME:-}" ]   || die "LT_USERNAME is not set. Run: export LT_USERNAME=\"your_username\""
  [ -n "${LT_ACCESS_KEY:-}" ] || die "LT_ACCESS_KEY is not set. Run: read -s LT_ACCESS_KEY && export LT_ACCESS_KEY"
}

# curl with Basic auth. The credentials go to curl on stdin as a config line,
# so they never appear in the command line, process list, logs or saved files.
lt_curl() {
  local u="${LT_USERNAME//\\/\\\\}"; u="${u//\"/\\\"}"
  local k="${LT_ACCESS_KEY//\\/\\\\}"; k="${k//\"/\\\"}"
  printf 'user = "%s:%s"\n' "$u" "$k" | curl --silent --show-error --location --config - "$@"
}

# Removes the access key and the username from a saved text file, in case a server echoed them.
scrub() {
  local f="$1"
  [ -f "$f" ] || return 0
  python3 -I - "$f" <<'PY'
import os, sys
p = sys.argv[1]
data = open(p, "rb").read(); new = data
for var in ("LT_ACCESS_KEY", "LT_USERNAME"):
    v = os.environ.get(var, "").encode()
    if len(v) >= 3:
        new = new.replace(v, b"<" + var.encode() + b">")
if new != data:
    open(p, "wb").write(new)
PY
}
