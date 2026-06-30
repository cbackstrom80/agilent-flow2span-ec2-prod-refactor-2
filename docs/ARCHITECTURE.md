# Architecture

## Data path

```text
NetFlow -> patched netflowreceiver -> flow2span connector -> traces + agilent.network metrics -> Splunk Observability
```

## Design decision

Earlier Flow2Span builds used legacy metric names plus Splunk MPM aggregation. This portable POC emits the curated Splunk namespace directly:

```text
agilent.network.*
```

That makes the POC easier to reason about and avoids dashboards pointing at MPM output names that do not exist yet.

## Metric layers

### Low-cardinality operational metrics

These are safe for 75 sites:

```text
agilent.network.site.qos.bits_per_second
agilent.network.site.qos.utilization_percent
agilent.network.link.qos.bits_per_second
agilent.network.link.qos.utilization_percent
agilent.network.link.capacity_bits_per_second
```

### Bounded top-talker metrics

These are capped by `top_talkers.limit` and `top_talkers.max_series_per_window`:

```text
agilent.network.top_talker.qos_app.bits_per_second
agilent.network.top_talker.client_qos.bits_per_second
agilent.network.top_talker.server_port_qos.bits_per_second
agilent.network.conversation.sample.bits_per_second
```

### Trace layer

Spans carry richer forensic attributes:

```text
agilent.network.conversation.id
agilent.network.conversation.name
site.name
client.site
server.site
link.name
link.speed_bps
qos.class
network.dscp.class
app.name
server.port
client.community
server.community
```

This lets you keep metric MTS low while still preserving conversation detail for APM search and Tag Spotlight.
