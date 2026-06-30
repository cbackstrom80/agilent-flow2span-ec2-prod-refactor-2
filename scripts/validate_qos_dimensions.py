#!/usr/bin/env python3
import json
import sys
from pathlib import Path

HIGH_CARDINALITY_FOR_AGGREGATES = {
    "source.address",
    "destination.address",
    "source.port",
    "destination.port",
    "trace_id",
    "span_id",
    "otel.trace_id",
    "otel.span_id",
    "flow.sequence_num",
    "flow.start",
    "flow.end",
    "flow.time_received",
}

REQUIRED_QOS = {
    "flow.tos": 184,
    "flow.dscp": 46,
    "network.ecn": 0,
    "flow.qos.name": "ef",
    "flow.qos.class": "voice",
}

def main() -> int:
    if len(sys.argv) != 2:
        print("usage: validate_qos_dimensions.py <fixture.json>", file=sys.stderr)
        return 2
    data = json.loads(Path(sys.argv[1]).read_text())
    attrs = data.get("attributes", {})
    for key, expected in REQUIRED_QOS.items():
        got = attrs.get(key)
        if got != expected:
            print(f"ERROR: {key} expected {expected!r}, got {got!r}", file=sys.stderr)
            return 1

    expected_dims = data.get("expected_aggregate_metric_dimensions", {})
    for metric, dims in expected_dims.items():
        dimset = set(dims)
        if metric.startswith("agilent.network.qos") or metric.startswith("agilent.network.site") or metric.startswith("agilent.network.link"):
            bad = sorted(dimset & HIGH_CARDINALITY_FOR_AGGREGATES)
            if bad:
                print(f"ERROR: aggregate metric {metric} contains high-cardinality dimensions: {bad}", file=sys.stderr)
                return 1

    print("OK: QoS fields present and aggregate metric dimensions are low-cardinality.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
