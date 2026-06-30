# APM TMS/MMS plan from span attributes

The collector puts stable network dimensions on spans so Splunk APM can generate useful Troubleshooting MetricSets (TMS) and Monitoring MetricSets (MMS) from span tags.

Recommended span tags to index first:

```text
site.name
qos.class
app.name
link.name
server.port
client.community
server.community
agilent.network.conversation.id
```

Recommended order:

1. Start with TMS indexing for `site.name`, `qos.class`, `app.name`, and `link.name`.
2. Use Tag Spotlight to confirm cardinality and usefulness.
3. Create MMS for low-cardinality operational combinations, such as `site.name + qos.class + app.name`.
4. Avoid MMS on raw `client.ip`, `server.ip`, or `trace.id` unless you intentionally scope it to a tiny demo service, because those can explode cardinality.

Notes:

- TMS are good for troubleshooting high-cardinality identities and historical comparisons.
- MMS are better for real-time monitoring and alerting.
- Custom MMS can use up to 5 custom dimensions and Splunk runs cardinality contribution analysis before activation.
- For custom MMS charts, filter on `sf_dimensionalized:true` and the `sf_mms_id` when using a multi-dimension MMS.

Suggested MMS ID:

```text
splunk_network_site_qos_app
```

Suggested MMS dimensions:

```text
site.name
qos.class
app.name
link.name
server.port
```

This makes the APM side complement the infrastructure metrics instead of replacing them.
