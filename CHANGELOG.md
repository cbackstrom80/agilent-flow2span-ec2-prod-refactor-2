# Changelog

## 0.3.2 - Interactive env bootstrap

- Updated `scripts/build_and_install_ec2.sh` to create `/etc/agilent-flow2span/env` automatically when missing.
- Prompts for `SPLUNK_REALM`, hidden `SPLUNK_ACCESS_TOKEN`, and deployment environment with safe defaults.
- Supports non-interactive env bootstrap with `sudo env SPLUNK_REALM=us0 SPLUNK_ACCESS_TOKEN='<token>' ...`.
- Repairs existing env files if required keys are missing or still set to placeholder values.
- Keeps env file permissions locked to `0600` and never prints the Splunk token.

## 0.3.1 - One-command EC2 lifecycle

- Upgraded `scripts/build_and_install_ec2.sh` into a full EC2 lifecycle entrypoint.
- Added `--fresh` cleanup switch to stop/remove old services and stale runtime directories before rebuild.
- Added default OS dependency installation with `--no-install-deps` escape hatch.
- Added `--install-go` switch to install Go 1.25 when missing or too old.
- Added `--purge-docker` optional cleanup for known old Docker test containers.
- Preserves `/etc/agilent-flow2span/env` by default so customers do not need to re-enter the token.
- Adds backup bundle creation under `/tmp/agilent-flow2span-backup-<timestamp>` during fresh cleanup.
- Added `--no-build`, `--no-install`, `--no-start`, and `--no-validate` switches for controlled field operations.

## 0.3.0 - EC2 production refactor

- Removed Docker Compose and test-scaffold runtime files.
- Removed debug exporters from production traces/metrics pipelines.
- Added `metric_profile: top_talkers_link_qos` for lean production MTS.
- Reduced `top_talkers.max_series_per_window` from `10000` to `500`.
- Updated configured exporter IPs to the customer-observed NetFlow source IPs.
- Added exporter auto-discovery fallback in connector code when exporter IPs are not explicitly configured but match a site CIDR.
- Added `scripts/ec2_preflight.sh` for live exporter/listener/QoS config validation.
- Added `scripts/build_and_install_ec2.sh` for one-command EC2 build/install flow.
- Hardened systemd install script with backups and journald retention caps.

## 0.2.0 - Agilent production package

- Removed synthetic NetFlow generator, 45k/100k stress harnesses, and link-outage simulator runtime.
- Changed emitted network metric namespace from `splunk.network.*` to `agilent.network.*`.
- Added EC2 uninstall, compile, install, validate, and rollback instructions.
- Kept the NetFlow QoS/DSCP patch and bounded top-talker metric model.
