#!/usr/bin/env bash
set -euo pipefail

# Run the collector in the foreground with the production EC2 config.
# This does not enable the debug exporter; it uses the same production config as systemd.

CONFIG="${1:-config/agilent-flow2span-production.yaml}"
BIN="${FLOW2SPAN_BIN:-}"

if [[ -z "$BIN" ]]; then
  if [[ -x ./dist/netflowotelcol ]]; then
    BIN=./dist/netflowotelcol
  else
    echo "Could not find collector binary. Build first or set FLOW2SPAN_BIN=/path/to/netflowotelcol" >&2
    exit 1
  fi
fi

exec "$BIN" --config "$CONFIG"
