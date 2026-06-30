# Trace drilldown model

The `agilent.network.conversation.sample.bits_per_second` metric is intentionally bounded. It includes:

```text
site.name
qos.class
app.name
conversation.id
conversation.name
trace.id
```

Use this for list/table charts and data links. The trace itself carries the richer span attributes:

```text
source.address
destination.address
source.port
destination.port
server.port
network.transport
flow.io.bytes
flow.io.packets
qos.class
network.dscp.class
link.name
client.community
server.community
```

The dashboard package includes an optional `signalfx_data_link` resource. Leave it disabled until the APM trace-search URL template is confirmed for the target realm and UI.
