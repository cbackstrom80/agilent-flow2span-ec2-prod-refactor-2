# EC2 production install

This package is designed to build and run directly on the customer EC2 Linux host. Docker Compose and synthetic test scaffolding are intentionally not part of the runtime path.

## One-command fresh install / rebuild

Use this command for customer-friendly rebuilds. If `/etc/agilent-flow2span/env` does not exist, the script prompts for the Splunk realm and ingest token, creates the env file securely, then continues.

```bash
sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --yes
```

For non-interactive use:

```bash
sudo env SPLUNK_REALM=us0 SPLUNK_ACCESS_TOKEN='<token>' \
  ./scripts/build_and_install_ec2.sh --fresh --install-go --yes
```

This is the preferred operational path. It stops and removes old known Flow2Span systemd services, backs up old config/service files under `/tmp/agilent-flow2span-backup-<timestamp>`, removes stale `/opt` runtime directories, preserves or creates `/etc/agilent-flow2span/env`, builds the collector, installs/registers the systemd service, starts it, and runs validation.

Use this variant only if old Docker test containers are known to exist:

```bash
sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --purge-docker --yes
```

## 1. Install dependencies

Amazon Linux / RHEL:

```bash
sudo dnf install -y git tar gzip make gcc python3 unzip curl tcpdump || sudo yum install -y git tar gzip make gcc python3 unzip curl tcpdump
```

Ubuntu/Debian:

```bash
sudo apt-get update
sudo apt-get install -y git tar gzip make gcc python3 unzip curl tcpdump ca-certificates
```

Install Go 1.25+:

```bash
cd /tmp
curl -LO https://go.dev/dl/go1.25.0.linux-amd64.tar.gz
sudo rm -rf /usr/local/go
sudo tar -C /usr/local -xzf go1.25.0.linux-amd64.tar.gz
export PATH=/usr/local/go/bin:$HOME/go/bin:$PATH
```

## 2. Configure environment

Manual env-file creation is optional. The one-command installer creates `/etc/agilent-flow2span/env` if it is missing and prompts for the required values.

Required values written by the script:

```env
SPLUNK_REALM=us0
SPLUNK_ACCESS_TOKEN=<hidden input>
DEPLOYMENT_ENVIRONMENT=AGILENT-NETWORK-PROD
DEPLOYMENT_ENVIRONMENT_KEY=deployment.environment
```

The file is installed with `0600` permissions and should not be copied into tickets, Slack, or GitHub.

## 3. Preflight before install

```bash
./scripts/ec2_preflight.sh config/agilent-flow2span-production.yaml
```

Confirm the observed exporter/source IPs match the config. This refactor includes the observed EC2 packet sources:

```text
10.177.1.200    site-wmtcsr01
10.177.64.200   site-wadcsr
10.177.131.200  site-yiscsr01
```

## 4. Build

```bash
./scripts/build_linux_amd64.sh
```

Expected binary:

```text
./dist/netflowotelcol
```

## 5. Install systemd service

```bash
sudo ./scripts/install_systemd_service.sh ./dist/netflowotelcol config/agilent-flow2span-production.yaml
```

The installer:

- copies the binary to `/opt/agilent-flow2span-otelcol/bin/netflowotelcol`
- copies config to `/opt/agilent-flow2span-otelcol/config/collector-config.yaml`
- backs up prior binary/config under `/opt/agilent-flow2span-otelcol/backups`
- creates `agilent-flow2span-otelcol.service`
- caps journald usage for the host
- starts the service

## 6. Validate service

```bash
sudo systemctl status agilent-flow2span-otelcol.service --no-pager
sudo journalctl -u agilent-flow2span-otelcol.service -n 200 --no-pager
sudo ss -lunpt | egrep ':2055|:4739|:6343|:4317|:4318|:8888|:8889'
```

## 7. Validate in Splunk Observability

Link QoS:

```python
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','link.name','qos.class']).publish(label='Link QoS bps')
```

Site QoS:

```python
A = data('agilent.network.site.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','qos.class']).publish(label='Site QoS bps')
```

DSCP to QoS:

```python
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['network.dscp','qos.class']).publish(label='DSCP to QoS')
```

## 8. Rollback

Backups are written to:

```text
/opt/agilent-flow2span-otelcol/backups
```

Example rollback:

```bash
sudo cp /opt/agilent-flow2span-otelcol/backups/netflowotelcol.<timestamp>.bak /opt/agilent-flow2span-otelcol/bin/netflowotelcol
sudo cp /opt/agilent-flow2span-otelcol/backups/collector-config.<timestamp>.yaml.bak /opt/agilent-flow2span-otelcol/config/collector-config.yaml
sudo systemctl restart agilent-flow2span-otelcol.service
```
