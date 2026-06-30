# Agilent Flow2Span EC2 production collector

This is the EC2-first production package for the Agilent Flow2Span custom OpenTelemetry Collector.

It is intended to run directly on a Linux EC2 host receiving real NetFlow/IPFIX traffic. Docker Compose, synthetic generators, stress harnesses, and outage simulators have been removed from this refactor.

## What changed in this EC2 refactor

- Removed Docker Compose/runtime scaffolding from the package.
- Removed debug exporters from the live traces and metrics pipelines.
- Added systemd-first build/install scripts for EC2.
- Added journald caps to avoid debug/log floods filling the instance.
- Replaced placeholder/test exporter IPs with the observed customer NetFlow source IPs:
  - `10.177.1.200` -> `site-wmtcsr01`
  - `10.177.64.200` -> `site-wadcsr`
  - `10.177.131.200` -> `site-yiscsr01`
- Added collector code fallback: if a live exporter IP is not explicitly configured but belongs to a configured site CIDR, the collector auto-associates it to that site so site/link/QoS rollups do not collapse to `unknown`.
- Set the lean production metric profile:
  - `metric_profile: top_talkers_link_qos`
- Capped top-talker series per window:
  - `max_series_per_window: 500`

## Metric namespace

All emitted network metrics are under:

```text
agilent.network.*
```

Key validation metrics:

```text
agilent.network.site.qos.bits_per_second
agilent.network.link.qos.bits_per_second
agilent.network.link.qos.utilization_percent
agilent.network.link.capacity_bits_per_second
agilent.network.top_talker.*
```

## Quick EC2 one-command build/install

For the customer, the preferred path is now a single lifecycle command. If `/etc/agilent-flow2span/env` does not exist, the script prompts for the Splunk realm and ingest token, writes the env file with `0600` permissions, then continues. The token prompt is hidden and the token is not printed.

```bash
sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --yes
```

For non-interactive use, pass the values through `sudo env`:

```bash
sudo env SPLUNK_REALM=us0 SPLUNK_ACCESS_TOKEN='<token>' \
  ./scripts/build_and_install_ec2.sh --fresh --install-go --yes
```

That command will:

```text
stop and disable old Flow2Span systemd services
back up old config/service files to /tmp/agilent-flow2span-backup-<timestamp>
remove old /opt runtime directories
preserve or create /etc/agilent-flow2span/env
install OS dependencies
install Go 1.25 if missing or too old
run EC2 preflight checks
compile ./dist/netflowotelcol
install/register agilent-flow2span-otelcol.service
start the service
run validate.sh
print the primary SignalFlow checks
```

Optional Docker cleanup, only if old Docker test containers are actually present:

```bash
sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --purge-docker --yes
```

Do not use `--wipe-env` unless you intentionally want to remove `/etc/agilent-flow2span/env` and re-enter the token.

## Preflight

Before or after install:

```bash
./scripts/ec2_preflight.sh config/agilent-flow2span-production.yaml
```

This validates the QoS config, shows configured exporters, checks live UDP listeners, and samples NetFlow/IPFIX source IPs.

## SignalFlow validation

Run with no dashboard filters first:

```python
A = data(
  'agilent.network.link.qos.bits_per_second',
  rollup='latest',
  extrapolation='last_value',
  maxExtrapolations=2
).sum(by=['site.name', 'link.name', 'qos.class']).publish(label='Agilent Link QoS bps')
```

```python
A = data(
  'agilent.network.site.qos.bits_per_second',
  rollup='latest',
  extrapolation='last_value',
  maxExtrapolations=2
).sum(by=['site.name', 'qos.class']).publish(label='Agilent Site QoS bps')
```

```python
A = data(
  'agilent.network.link.qos.bits_per_second',
  rollup='latest',
  extrapolation='last_value',
  maxExtrapolations=2
).sum(by=['network.dscp', 'qos.class']).publish(label='DSCP to QoS')
```
