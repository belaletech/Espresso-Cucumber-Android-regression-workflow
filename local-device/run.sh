#!/usr/bin/env bash
# Way 2: run the tests on a local physical Android phone (USB).
# Only physical phones are used. See --help for options.
KIND=device exec "$(dirname "$0")/../scripts/_local.sh" "$@"
