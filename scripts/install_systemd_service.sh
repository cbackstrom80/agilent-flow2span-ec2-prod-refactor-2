#!/usr/bin/env bash
set -euo pipefail

# Installs the EC2/systemd production Agilent Flow2Span collector.
# Usage: sudo ./scripts/install_systemd_service.sh ./dist/netflowotelcol config/agilent-flow2span-production.yaml

BIN_SRC="${1:-}"
CFG_SRC="${2:-config/agilent-flow2span-production.yaml}"
INSTALL_DIR="/opt/agilent-flow2span-otelcol"
SERVICE_NAME="agilent-flow2span-otelcol.service"
ENV_DIR="/etc/agilent-flow2span"
ENV_FILE="${ENV_FILE:-$ENV_DIR/env}"
JOURNAL_CONF_DIR="/etc/systemd/journald.conf.d"
JOURNAL_CONF="$JOURNAL_CONF_DIR/99-agilent-flow2span.conf"
TS="$(date -u +%Y%m%dT%H%M%SZ)"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0 /path/to/netflowotelcol config/agilent-flow2span-production.yaml" >&2
  exit 1
fi

if [[ -z "$BIN_SRC" || ! -f "$BIN_SRC" ]]; then
  echo "Binary not found: $BIN_SRC" >&2
  exit 1
fi
if [[ ! -f "$CFG_SRC" ]]; then
  echo "Config not found: $CFG_SRC" >&2
  exit 1
fi
if [[ ! -f "$ENV_FILE" ]]; then
  mkdir -p "$ENV_DIR"
  cat > "$ENV_FILE.example" <<'ENV'
SPLUNK_REALM=us0
SPLUNK_ACCESS_TOKEN=REPLACE_WITH_PRODUCTION_INGEST_TOKEN
DEPLOYMENT_ENVIRONMENT=AGILENT-NETWORK-PROD
DEPLOYMENT_ENVIRONMENT_KEY=deployment.environment
ENV
  chmod 600 "$ENV_FILE.example"
  echo "Missing $ENV_FILE. Created $ENV_FILE.example. Copy it to $ENV_FILE and set the token." >&2
  exit 2
fi

mkdir -p "$INSTALL_DIR/bin" "$INSTALL_DIR/config" "$INSTALL_DIR/backups" "$ENV_DIR"

if [[ -f "$INSTALL_DIR/bin/netflowotelcol" ]]; then
  cp "$INSTALL_DIR/bin/netflowotelcol" "$INSTALL_DIR/backups/netflowotelcol.$TS.bak"
fi
if [[ -f "$INSTALL_DIR/config/collector-config.yaml" ]]; then
  cp "$INSTALL_DIR/config/collector-config.yaml" "$INSTALL_DIR/backups/collector-config.$TS.yaml.bak"
fi

cp "$BIN_SRC" "$INSTALL_DIR/bin/netflowotelcol"
cp "$CFG_SRC" "$INSTALL_DIR/config/collector-config.yaml"
chmod +x "$INSTALL_DIR/bin/netflowotelcol"
chmod 600 "$ENV_FILE"

# Prevent debug/log floods from filling the customer EC2 instance.
mkdir -p "$JOURNAL_CONF_DIR"
cat > "$JOURNAL_CONF" <<'JOURNAL'
[Journal]
SystemMaxUse=500M
RuntimeMaxUse=200M
MaxRetentionSec=7day
JOURNAL
systemctl restart systemd-journald || true

cat > "/etc/systemd/system/$SERVICE_NAME" <<UNIT
[Unit]
Description=Agilent Flow2Span OpenTelemetry Collector
After=network-online.target
Wants=network-online.target

[Service]
User=root
Group=root
EnvironmentFile=-$ENV_FILE
ExecStart=$INSTALL_DIR/bin/netflowotelcol --config=$INSTALL_DIR/config/collector-config.yaml
Restart=always
RestartSec=5
StartLimitIntervalSec=300
StartLimitBurst=20
LimitNOFILE=1048576
WorkingDirectory=$INSTALL_DIR
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable "$SERVICE_NAME"

if [[ "${SKIP_START:-0}" == "1" || "${SKIP_START:-false}" == "true" ]]; then
  echo "Installed and enabled $SERVICE_NAME, but did not start because SKIP_START was set."
else
  systemctl restart "$SERVICE_NAME"
  systemctl status "$SERVICE_NAME" --no-pager
fi
