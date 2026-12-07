#!/usr/bin/env bash
# Way 1: run the tests on a local Android emulator.
# Only emulators are used. See --help for options.
KIND=emulator exec "$(dirname "$0")/../scripts/_local.sh" "$@"
