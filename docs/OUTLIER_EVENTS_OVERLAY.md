# Outlier conversation events overlay

This patch keeps low-MTS network metrics as the primary dashboard signal and adds custom Splunk Observability events for only the conversations that are worth annotating.

## What gets sent

The connector emits `USER_DEFINED` events with:

- `eventType`: `agilent.network.outlier.conversation`
- Endpoint: `https://ingest.<realm>.observability.splunkcloud.com/v2/event` unless `SPLUNK_OUTLIER_EVENTS_ENDPOINT` is set
- Auth header: `X-SF-TOKEN`

Events are emitted only from the metrics-side connector instance to avoid duplicate events from the traces path.

## Selection logic

A conversation is emitted as an event when any of these are true:

- it is marked as trace-control duress
- its rank is <= `SPLUNK_OUTLIER_EVENTS_TOP_RANK`
- its link utilization/share is >= `SPLUNK_OUTLIER_EVENTS_MIN_UTILIZATION`
- its bits/sec is >= `SPLUNK_OUTLIER_EVENTS_MIN_BPS`

The default maximum is `SPLUNK_OUTLIER_EVENTS_MAX_PER_WINDOW=25` per 30-second window.

Set this to only event on true duress:

```bash
SPLUNK_OUTLIER_EVENTS_DURESS_ONLY=true
```

## Dimensions versus properties

Bounded values are dimensions so events can overlay/filter cleanly:

```text
deployment.environment
site.name
link.name
qos.class
app.name
network.dscp.class
traffic.direction
event.severity
outlier.reason
```

High-cardinality conversation context is stored as properties, not dimensions:

```text
conversation.id
conversation.name
source.address
destination.address
source.port
destination.port
network.transport
bits_per_second
bytes
packets
flows
link.speed_bps
utilization_percent
top_talker.rank
top_talker.score_key
trace.id
client.community
server.community
```

## Test one event manually

```bash
set -a
source .env
set +a
./scripts/send_test_outlier_event.sh
```

Then search/overlay events in Splunk Observability for:

```text
agilent.network.outlier.conversation
```

## Recommended dashboard use

Use events as overlay annotations on charts like:

```python
data('agilent.network.link.qos.bits_per_second', rollup='latest').sum(by=['site.name','link.name','qos.class']).publish()
```

The story becomes:

1. Metric chart shows site/link/QoS pressure.
2. Event marker explains the outlier conversation.
3. Event properties show source/destination/app/QoS/bytes/packets/rank.
4. Optional `trace.id` property opens the sampled trace when traces are useful.
