# Required APM TMS/MMS for the 75-site network POC

This POC sends both bounded `agilent.network.*` infrastructure metrics and APM traces from the same NetFlow conversations.

## Why TMS/MMS matter here

The metrics dashboards answer: `which site/link/QoS/app is hot?`

The trace layer answers: `which specific conversation caused it?`

To make that trace layer useful in Splunk APM, index a small set of span attributes and create a few custom MMS. Splunk APM creates Troubleshooting MetricSets (TMS) when span tags are indexed. Custom Monitoring MetricSets (MMS) can then be created from service-level indexed span attributes.

## Span attributes emitted by the collector

Every representative network span includes:

```text
service.name = agilent-flow2span
service.namespace = agilent.network
agilent.network.kind = netflow_conversation
agilent.network.site.name
agilent.network.link.name
agilent.network.qos.class
agilent.network.app.name
agilent.network.conversation.id
agilent.network.conversation.name
agilent.network.client.community
agilent.network.server.community
site.name
link.name
qos.class
app.name
client.community
server.community
```

## Required TMS

Create service-scoped indexed span tags for:

```text
agilent.network.site.name
agilent.network.link.name
agilent.network.qos.class
agilent.network.app.name
agilent.network.conversation.id
agilent.network.duress
agilent.network.duress.reason
```

Use `agilent.network.conversation.id` for troubleshooting and data links, not broad monitoring charts.

## Required MMS

Create these service-level custom MMS for service `agilent-flow2span`:

```text
MMS ID: network_site_qos
Dimensions: agilent.network.site.name, agilent.network.qos.class

MMS ID: network_site_link_qos
Dimensions: agilent.network.site.name, agilent.network.link.name, agilent.network.qos.class

MMS ID: network_site_qos_app
Dimensions: agilent.network.site.name, agilent.network.qos.class, agilent.network.app.name

MMS ID: network_site_qos_duress
Dimensions: agilent.network.site.name, agilent.network.qos.class, agilent.network.duress
```

Do **not** create an MMS containing `agilent.network.conversation.id` at first. That tag is intentionally for trace drilldown/TMS, not real-time MMS monitoring.

## UI activation steps

1. Run the POC until traces are visible in APM.
2. Go to **APM > APM Configuration > APM MetricSets** or **Settings > APM & RUM MetricSets**.
3. Add the required service-scoped indexed span tags above.
4. Start cardinality analysis.
5. Activate the TMS if the analysis passes.
6. Add the three custom MMS definitions above.
7. Wait for MMS analysis to complete, then activate.
8. Confirm the MMS IDs exactly match:
   - `network_site_qos`
   - `network_site_link_qos`
   - `network_site_qos_app`
   - `network_site_qos_duress`

## Why the package does not force-create TMS/MMS

Splunk APM runs a cardinality contribution analysis before activation. The UI/API workflow is entitlement-sensitive and may require admin permissions. This package includes the exact required tag/MMS plan in `apm_metricsets/required_tms_mms.yaml` so the activation is repeatable without risking a hidden cardinality overrun.
