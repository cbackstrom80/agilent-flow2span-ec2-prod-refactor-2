#!/usr/bin/env bash
set -euo pipefail

SERVICE="${SERVICE:-agilent-flow2span-otelcol.service}"
ENV_VALUE="${DEPLOYMENT_ENVIRONMENT:-AGILENT-NETWORK-PROD}"
SINCE="${SINCE:-20m}"

echo '== Agilent Flow2Span EC2 production validation =='
echo

echo '1) Service status'
sudo systemctl status "$SERVICE" --no-pager || true
echo

echo '2) Listener status'
sudo ss -lunpt | egrep ':2055|:4739|:6343|:4317|:4318|:8888|:8889' || true
echo

echo '3) Recent collector warnings/errors'
sudo journalctl -u "$SERVICE" --since "$SINCE" --no-pager \
  | egrep -i 'error|warn|panic|fatal|qos|dscp|exporter|signalfx|failed|429|oom|no space' \
  | tail -120 || true
echo

echo '4) Collector self-metrics summary'
metrics=$(curl -4 -s http://127.0.0.1:8888/metrics || true)
sent_points=$(printf '%s\n' "$metrics" | awk '/otelcol_exporter_sent_metric_points_total/ && /exporter="signalfx"/ {v=$NF} END{print v+0}')
failed_points=$(printf '%s\n' "$metrics" | awk '/otelcol_exporter_send_failed_metric_points_total/ && /exporter="signalfx"/ {v=$NF} END{print v+0}')
sent_spans=$(printf '%s\n' "$metrics" | awk '/otelcol_exporter_sent_spans_total/ && /exporter="otlphttp\/splunktraces"/ {v=$NF} END{print v+0}')

printf '  signalfx sent metric points:       %s\n' "$sent_points"
printf '  signalfx failed metric points:     %s\n' "$failed_points"
printf '  splunk traces sent spans:          %s\n' "$sent_spans"
echo

if [[ "$sent_points" -gt 0 && "$failed_points" -eq 0 ]]; then
  echo "PASS: SignalFx metric export is active. Confirm agilent.network.* metrics in Splunk Metric Finder."
else
  echo "WARN/FAIL: Pipeline is not fully proven yet. Confirm real NetFlow is arriving and review collector logs."
fi

echo
echo '5) Run these SignalFlow checks with no filters first:'
cat <<SF
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','link.name','qos.class']).publish(label='Link QoS bps')
A = data('agilent.network.site.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','qos.class']).publish(label='Site QoS bps')
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['network.dscp','qos.class']).publish(label='DSCP to QoS')
SF

echo
printf 'Then add env filter: deployment.environment=%s\n' "$ENV_VALUE"
