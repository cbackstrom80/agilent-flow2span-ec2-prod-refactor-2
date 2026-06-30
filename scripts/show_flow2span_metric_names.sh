#!/usr/bin/env bash
set -euo pipefail

SERVICE="${1:-agilent-flow2span-otelcol.service}"
SINCE="${SINCE:-20m}"

sudo journalctl -u "$SERVICE" --since "$SINCE" --no-pager 2>&1 \
  | grep -E "agilent\.network\.|Metric #|Name:" \
  | sed -n '1,200p'
