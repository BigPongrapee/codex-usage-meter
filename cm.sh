#!/bin/bash
set -euo pipefail
cd -- "$(dirname -- "$0")"
if [[ ! -f CodexMeter.swift ]]; then
  echo 'Error: Place this script next to CodexMeter.swift.' >&2
  exit 1
fi
if ! command -v codex >/dev/null 2>&1; then
  echo 'Error: codex CLI not found in PATH.' >&2
  exit 1
fi
echo 'Compiling Codex Meter...'
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT
swiftc CodexMeter.swift -o "$tmp/CodexMeter"
pkill -x CodexMeter 2>/dev/null || true
mv -f "$tmp/CodexMeter" ./CodexMeter
nohup "$PWD/CodexMeter" </dev/null >"$PWD/CodexMeter.log" 2>&1 &
echo 'Codex Meter launched. You can close Terminal.'
