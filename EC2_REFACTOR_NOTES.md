# EC2 refactor notes

This build removes the old test/runtime assumptions and makes the package customer-host first.

## Key fixes

1. **No Docker runtime path**
   - Removed Docker Compose and container run helpers.
   - Systemd is now the primary runtime.

2. **No production debug exporter**
   - Metrics pipeline exports only to `signalfx`.
   - Traces pipeline exports only to `otlphttp/splunktraces`.
   - Collector service telemetry log level is `info`.
   - Installer caps journald at 500 MB system / 200 MB runtime.

3. **Exporter source IPs fixed**
   The EC2 triage showed live NetFlow arriving from:

   ```text
   10.177.1.200
   10.177.64.200
   10.177.131.200
   ```

   The production config now maps these to the customer sites instead of the old placeholder/test-scaffold IPs.

4. **Exporter auto-discovery fallback**
   If future live exporter IPs are not explicitly configured but belong to a configured site CIDR, the connector synthesizes a site-scoped exporter match so `site.name`, `link.name`, and `qos.class` rollups are not forced to `unknown`.

5. **Lean production metrics**
   - `metric_profile: top_talkers_link_qos`
   - `top_talkers.max_series_per_window: 500`
   - All metrics stay in the `agilent.network.*` namespace.

## First validation query

```python
A = data(
  'agilent.network.link.qos.bits_per_second',
  rollup='latest',
  extrapolation='last_value',
  maxExtrapolations=2
).sum(by=['site.name', 'link.name', 'qos.class']).publish(label='Agilent Link QoS bps')
```

## Second validation query

```python
A = data(
  'agilent.network.site.qos.bits_per_second',
  rollup='latest',
  extrapolation='last_value',
  maxExtrapolations=2
).sum(by=['site.name', 'qos.class']).publish(label='Agilent Site QoS bps')
```
