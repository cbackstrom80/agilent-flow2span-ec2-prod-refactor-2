#!/usr/bin/env bash
set -euo pipefail

CONFIG="${1:-config/agilent-flow2span-production.yaml}"
FLOW_PORTS="${FLOW_PORTS:-2055 4739 6343}"
SAMPLE_SECONDS="${SAMPLE_SECONDS:-15}"

if [[ ! -f "$CONFIG" ]]; then
  echo "ERROR: config not found: $CONFIG" >&2
  exit 2
fi

echo "== EC2 Flow2Span preflight =="
echo "Config: $CONFIG"
echo "Ports:  $FLOW_PORTS"
echo

echo "== OS / disk / memory =="
uname -a || true
df -h || true
free -h || true
echo

echo "== Config checks =="
python3 - <<PY
import sys, yaml
path = "$CONFIG"
with open(path) as f:
    cfg = yaml.safe_load(f)
flow = cfg.get('connectors', {}).get('flow2span', {})
qos = flow.get('qos', {})
top = flow.get('top_talkers', {})
print('metric_profile=', flow.get('metric_profile'))
print('service_namespace=', flow.get('service_map', {}).get('service_namespace'))
print('qos.enabled=', qos.get('enabled'))
print('qos.emit_on_metrics=', qos.get('emit_on_metrics'))
print('qos.emit_on_link_qos_metrics=', qos.get('emit_on_link_qos_metrics'))
print('qos.derive_dscp_from_tos=', qos.get('derive_dscp_from_tos'))
print('top_talkers.limit=', top.get('limit'))
print('top_talkers.max_series_per_window=', top.get('max_series_per_window'))
print('exporters=')
for e in flow.get('exporters', []):
    print('  - {name} {ip} site={site} priority={priority}'.format(**{
        'name': e.get('name'), 'ip': e.get('ip'), 'site': e.get('site'), 'priority': e.get('priority')
    }))
PY

echo
echo "== Listener check =="
ss -lunpt 2>/dev/null | egrep ':2055|:4739|:6343|:4317|:4318|:8888|:8889' || true

echo
echo "== NetFlow/IPFIX/sFlow packet source sample =="
if ! command -v tcpdump >/dev/null 2>&1; then
  echo "tcpdump not installed; skipping packet sample."
else
  filter=""
  for p in $FLOW_PORTS; do
    if [[ -z "$filter" ]]; then
      filter="udp port $p"
    else
      filter="$filter or udp port $p"
    fi
  done
  echo "Sampling for ${SAMPLE_SECONDS}s: $filter"
  tmp="$(mktemp)"
  timeout "$SAMPLE_SECONDS" tcpdump -n -i any -c 100 "$filter" > "$tmp" 2>&1 || true
  cat "$tmp" | tail -40
  echo
  echo "Observed exporter/source IPs:"
  awk '/ IP / {print $5}' "$tmp" | sed -E 's/^([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)\..*/\1/' | sort | uniq -c | sort -nr || true
  rm -f "$tmp"
fi

echo
echo "== SignalFlow validation =="
cat <<'SF'
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','link.name','qos.class']).publish(label='Link QoS bps')
A = data('agilent.network.site.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','qos.class']).publish(label='Site QoS bps')
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['network.dscp','qos.class']).publish(label='DSCP to QoS')
SF
