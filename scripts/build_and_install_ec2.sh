#!/usr/bin/env bash
set -euo pipefail

# One-command EC2 production lifecycle for Agilent Flow2Span.
#
# Customer-friendly usage:
#   sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --yes
#
# What --fresh does:
#   - stops/disables/removes old known systemd units
#   - backs up old config/service files to /tmp/agilent-flow2span-backup-<timestamp>
#   - removes old /opt collector runtime directories
#   - preserves /etc/agilent-flow2span/env unless --wipe-env is explicitly supplied
#   - builds ./dist/netflowotelcol
#   - installs/registers agilent-flow2span-otelcol.service
#   - starts the service
#   - runs validation
#
# This script does not print Splunk tokens.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

CONFIG="${CONFIG:-config/agilent-flow2span-production.yaml}"
ENV_FILE="${ENV_FILE:-/etc/agilent-flow2span/env}"
BIN="./dist/netflowotelcol"
SERVICE_NAME="${SERVICE_NAME:-agilent-flow2span-otelcol.service}"
INSTALL_DIR="${INSTALL_DIR:-/opt/agilent-flow2span-otelcol}"
BACKUP_ROOT="${BACKUP_ROOT:-/tmp}"
TS="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP_DIR="${BACKUP_ROOT}/agilent-flow2span-backup-${TS}"

DO_FRESH=false
DO_INSTALL_DEPS=true
DO_INSTALL_GO=false
DO_BUILD=true
DO_INSTALL=true
DO_VALIDATE=true
DO_PURGE_DOCKER=false
WIPE_ENV=false
YES=false
SKIP_START=false

usage() {
  cat <<'USAGE'
Usage:
  sudo ./scripts/build_and_install_ec2.sh [options]

Most common customer command:
  sudo ./scripts/build_and_install_ec2.sh --fresh --install-go --yes

If /etc/agilent-flow2span/env does not exist, the script prompts for
Splunk realm and a hidden ingest token, then creates the env file securely.

Options:
  --fresh             Stop/remove old services and runtime dirs before build/install.
  --install-deps      Install OS dependencies. Default: on.
  --no-install-deps   Skip OS dependency install.
  --install-go        Install Go 1.25 linux/amd64 first if Go is missing or too old.
  --purge-docker      Remove known old Flow2Span Docker containers/images/logs if Docker exists.
  --wipe-env          Also remove /etc/agilent-flow2span/env. Dangerous; normally do not use.
  --config <path>     Collector config to install. Default: config/agilent-flow2span-production.yaml
  --env-file <path>   Env file to preserve/use. Default: /etc/agilent-flow2span/env
  --no-build          Skip compile step and use existing ./dist/netflowotelcol.
  --no-install        Skip systemd install/register step.
  --no-start          Install service but do not start it.
  --no-validate       Skip validate.sh at the end.
  --yes               Non-interactive confirmation for --fresh/cleanup operations.
  -h, --help          Show this help.

Environment overrides:
  CONFIG, ENV_FILE, SERVICE_NAME, INSTALL_DIR, BACKUP_ROOT
USAGE
}

log() { printf '
== %s ==
' "$*"; }
warn() { printf 'WARN: %s
' "$*" >&2; }
fatal() { printf 'ERROR: %s
' "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --fresh|--clean|--reset)
      DO_FRESH=true; shift ;;
    --install-deps)
      DO_INSTALL_DEPS=true; shift ;;
    --no-install-deps)
      DO_INSTALL_DEPS=false; shift ;;
    --install-go)
      DO_INSTALL_GO=true; shift ;;
    --purge-docker)
      DO_PURGE_DOCKER=true; shift ;;
    --wipe-env)
      WIPE_ENV=true; shift ;;
    --config)
      CONFIG="${2:-}"; shift 2 ;;
    --env-file)
      ENV_FILE="${2:-}"; shift 2 ;;
    --no-build)
      DO_BUILD=false; shift ;;
    --no-install)
      DO_INSTALL=false; shift ;;
    --no-start)
      SKIP_START=true; shift ;;
    --no-validate)
      DO_VALIDATE=false; shift ;;
    --yes|-y)
      YES=true; shift ;;
    -h|--help)
      usage; exit 0 ;;
    *)
      fatal "Unknown argument: $1. Run with --help." ;;
  esac
done

require_root_for_install() {
  if [[ "$DO_FRESH" == true || "$DO_INSTALL" == true || "$DO_INSTALL_GO" == true || "$DO_INSTALL_DEPS" == true ]]; then
    [[ $EUID -eq 0 ]] || fatal "Run with sudo for --fresh, --install-go, or systemd install."
  fi
}

confirm_fresh() {
  if [[ "$DO_FRESH" != true ]]; then
    return 0
  fi
  if [[ "$YES" == true ]]; then
    return 0
  fi
  cat <<CONFIRM
This will clean the old Agilent Flow2Span runtime before rebuilding/installing.
It will preserve $ENV_FILE unless --wipe-env is supplied.
Backups will be written to: $BACKUP_DIR

CONFIRM
  read -r -p "Continue? Type YES: " answer
  [[ "$answer" == "YES" ]] || fatal "Aborted."
}

backup_if_exists() {
  local path="$1"
  if [[ -e "$path" ]]; then
    mkdir -p "$BACKUP_DIR"
    local safe
    safe="$(echo "$path" | sed 's#^/##; s#/#_#g')"
    if [[ -f "$path" ]]; then
      cp -a "$path" "$BACKUP_DIR/${safe}" || true
    elif [[ -d "$path" ]]; then
      mkdir -p "$BACKUP_DIR/${safe}"
      # Avoid copying huge binaries/logs; preserve config/backups only.
      find "$path" -maxdepth 3 -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.conf' -o -name '*.service' \)         -exec cp --parents {} "$BACKUP_DIR/${safe}" \; 2>/dev/null || true
    fi
  fi
}

cleanup_systemd_unit() {
  local unit="$1"
  if systemctl list-unit-files --no-pager 2>/dev/null | awk '{print $1}' | grep -qx "$unit"     || [[ -f "/etc/systemd/system/$unit" ]]; then
    echo "Cleaning service: $unit"
    systemctl stop "$unit" 2>/dev/null || true
    systemctl disable "$unit" 2>/dev/null || true
    backup_if_exists "/etc/systemd/system/$unit"
    rm -f "/etc/systemd/system/$unit"
  fi
}

fresh_cleanup() {
  log "Fresh cleanup"
  mkdir -p "$BACKUP_DIR"

  backup_if_exists "$INSTALL_DIR"
  backup_if_exists "/opt/flow2span-otelcol"
  backup_if_exists "/opt/flow2span"
  backup_if_exists "/etc/systemd/system/$SERVICE_NAME"
  backup_if_exists "/etc/systemd/system/flow2span-collector.service"
  backup_if_exists "/etc/systemd/system/flow2spanotelcol.service"

  cleanup_systemd_unit "$SERVICE_NAME"
  cleanup_systemd_unit "flow2span-collector.service"
  cleanup_systemd_unit "flow2spanotelcol.service"

  systemctl daemon-reload || true
  systemctl reset-failed || true

  rm -rf "$INSTALL_DIR"
  rm -rf /opt/flow2span-otelcol /opt/flow2span

  if [[ "$WIPE_ENV" == true ]]; then
    backup_if_exists "$ENV_FILE"
    rm -f "$ENV_FILE"
    warn "Removed $ENV_FILE because --wipe-env was supplied."
  else
    echo "Preserving env file: $ENV_FILE"
  fi

  if [[ "$DO_PURGE_DOCKER" == true ]]; then
    log "Docker cleanup"
    if command -v docker >/dev/null 2>&1; then
      docker rm -f agilent-flow2span-collector splunk-network-flow2span-poc-generator splunk-network-link-outage-sim 2>/dev/null || true
      docker system prune -f 2>/dev/null || true
    else
      echo "Docker not installed; skipping."
    fi
  fi

  echo "Backup directory: $BACKUP_DIR"
}

env_get() {
  local key="$1"
  local file="$2"
  [[ -f "$file" ]] || return 0
  awk -F= -v k="$key" '$1 == k {sub(/^[^=]*=/, ""); print; exit}' "$file" 2>/dev/null || true
}

is_placeholder_or_empty() {
  local value="${1:-}"
  [[ -z "$value" ]] && return 0
  [[ "$value" == "REPLACE_WITH_PRODUCTION_INGEST_TOKEN" ]] && return 0
  [[ "$value" == "REPLACE_ME" ]] && return 0
  [[ "$value" == "<REDACTED>" ]] && return 0
  [[ "$value" == "CHANGEME" ]] && return 0
  return 1
}

require_tty_or_env() {
  local missing="$1"
  if [[ ! -t 0 || ! -t 1 ]]; then
    fatal "Missing $missing and no interactive TTY is available. Run interactively or pass values like: sudo env SPLUNK_REALM=us0 SPLUNK_ACCESS_TOKEN='<token>' ./scripts/build_and_install_ec2.sh --fresh --install-go --yes"
  fi
}

prompt_value() {
  local prompt="$1"
  local default_value="${2:-}"
  local value=""
  if [[ -n "$default_value" ]]; then
    read -r -p "$prompt [$default_value]: " value
    printf '%s' "${value:-$default_value}"
  else
    read -r -p "$prompt: " value
    printf '%s' "$value"
  fi
}

prompt_secret() {
  local prompt="$1"
  local value=""
  read -r -s -p "$prompt: " value
  echo >&2
  printf '%s' "$value"
}

write_env_file() {
  local file="$1"
  local realm="$2"
  local token="$3"
  local deployment_env="$4"
  local tmp
  tmp="$(mktemp)"
  umask 077
  cat > "$tmp" <<ENV
# Generated by scripts/build_and_install_ec2.sh on $(date -u +%Y-%m-%dT%H:%M:%SZ)
# Do not commit or share this file. It contains the Splunk ingest token.

SPLUNK_REALM=$realm
SPLUNK_ACCESS_TOKEN=$token
DEPLOYMENT_ENVIRONMENT=$deployment_env
DEPLOYMENT_ENVIRONMENT_KEY=deployment.environment

# Trace sampling control. Metrics stay always-on; traces are bounded.
TRACE_BASELINE_PER_SITE_PER_MINUTE=1
TRACE_DURESS_PER_SITE_PER_MINUTE=20
TRACE_GLOBAL_MAX_PER_MINUTE=1500
TRACE_DURESS_UTILIZATION_THRESHOLD=85
TRACE_REALTIME_QOS_UTILIZATION_THRESHOLD=65
TRACE_DURESS_RECOVERY_MINUTES=5

# Sparse outlier events. Keep high-card conversation detail in events/logs, not MTS.
SPLUNK_OUTLIER_EVENTS_ENABLED=true
SPLUNK_OUTLIER_EVENTS_ENDPOINT=
SPLUNK_OUTLIER_EVENTS_MAX_PER_WINDOW=25
SPLUNK_OUTLIER_EVENTS_TOP_RANK=3
SPLUNK_OUTLIER_EVENTS_MIN_BPS=50000000
SPLUNK_OUTLIER_EVENTS_MIN_UTILIZATION=15
SPLUNK_OUTLIER_EVENTS_MIN_LINK_SHARE=15
SPLUNK_OUTLIER_EVENTS_DURESS_ONLY=false
ENV
  install -m 600 "$tmp" "$file"
  rm -f "$tmp"
}

set_env_key() {
  local file="$1"
  local key="$2"
  local value="$3"
  local tmp found="false"
  tmp="$(mktemp)"
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" == "$key="* ]]; then
      printf '%s=%s\n' "$key" "$value" >> "$tmp"
      found="true"
    else
      printf '%s\n' "$line" >> "$tmp"
    fi
  done < "$file"
  if [[ "$found" != "true" ]]; then
    printf '%s=%s\n' "$key" "$value" >> "$tmp"
  fi
  install -m 600 "$tmp" "$file"
  rm -f "$tmp"
}

ensure_env_file() {
  log "Environment file check"
  mkdir -p "$(dirname "$ENV_FILE")"

  local realm token deployment_env
  if [[ ! -f "$ENV_FILE" ]]; then
    echo "Env file not found: $ENV_FILE"
    echo "Creating it now. The Splunk token prompt is hidden and will not be printed."

    realm="${SPLUNK_REALM:-}"
    if is_placeholder_or_empty "$realm"; then
      require_tty_or_env "SPLUNK_REALM"
      realm="$(prompt_value 'Splunk realm' 'us0')"
    fi

    token="${SPLUNK_ACCESS_TOKEN:-}"
    if is_placeholder_or_empty "$token"; then
      require_tty_or_env "SPLUNK_ACCESS_TOKEN"
      token="$(prompt_secret 'Splunk ingest access token')"
    fi
    if is_placeholder_or_empty "$token"; then
      fatal "SPLUNK_ACCESS_TOKEN cannot be empty."
    fi

    deployment_env="${DEPLOYMENT_ENVIRONMENT:-}"
    if is_placeholder_or_empty "$deployment_env"; then
      if [[ -t 0 && -t 1 ]]; then
        deployment_env="$(prompt_value 'Deployment environment' 'AGILENT-NETWORK-PROD')"
      else
        deployment_env="AGILENT-NETWORK-PROD"
      fi
    fi

    write_env_file "$ENV_FILE" "$realm" "$token" "$deployment_env"
    chmod 600 "$ENV_FILE" || true
    echo "Created secure env file: $ENV_FILE"
    echo "Realm: $realm"
    echo "Deployment environment: $deployment_env"
    return 0
  fi

  chmod 600 "$ENV_FILE" || true
  echo "Using existing env file: $ENV_FILE"

  realm="$(env_get SPLUNK_REALM "$ENV_FILE")"
  token="$(env_get SPLUNK_ACCESS_TOKEN "$ENV_FILE")"
  deployment_env="$(env_get DEPLOYMENT_ENVIRONMENT "$ENV_FILE")"

  local changed="false"

  if is_placeholder_or_empty "$realm"; then
    realm="${SPLUNK_REALM:-}"
    if is_placeholder_or_empty "$realm"; then
      require_tty_or_env "SPLUNK_REALM"
      realm="$(prompt_value 'Splunk realm' 'us0')"
    fi
    set_env_key "$ENV_FILE" SPLUNK_REALM "$realm"
    changed="true"
  fi

  if is_placeholder_or_empty "$token"; then
    token="${SPLUNK_ACCESS_TOKEN:-}"
    if is_placeholder_or_empty "$token"; then
      require_tty_or_env "SPLUNK_ACCESS_TOKEN"
      token="$(prompt_secret 'Splunk ingest access token')"
    fi
    if is_placeholder_or_empty "$token"; then
      fatal "SPLUNK_ACCESS_TOKEN cannot be empty."
    fi
    set_env_key "$ENV_FILE" SPLUNK_ACCESS_TOKEN "$token"
    changed="true"
  fi

  if is_placeholder_or_empty "$deployment_env"; then
    deployment_env="${DEPLOYMENT_ENVIRONMENT:-AGILENT-NETWORK-PROD}"
    set_env_key "$ENV_FILE" DEPLOYMENT_ENVIRONMENT "$deployment_env"
    changed="true"
  fi

  if is_placeholder_or_empty "$(env_get DEPLOYMENT_ENVIRONMENT_KEY "$ENV_FILE")"; then
    set_env_key "$ENV_FILE" DEPLOYMENT_ENVIRONMENT_KEY "deployment.environment"
    changed="true"
  fi

  if [[ "$changed" == "true" ]]; then
    echo "Updated missing required values in $ENV_FILE"
  fi

  echo "Realm: $(env_get SPLUNK_REALM "$ENV_FILE")"
  echo "Deployment environment: $(env_get DEPLOYMENT_ENVIRONMENT "$ENV_FILE")"
}


install_os_deps() {
  if [[ "$DO_INSTALL_DEPS" != true ]]; then
    return 0
  fi
  log "OS dependency install/check"
  if command -v apt-get >/dev/null 2>&1; then
    apt-get update
    DEBIAN_FRONTEND=noninteractive apt-get install -y git tar gzip make gcc python3 python3-yaml unzip curl tcpdump ca-certificates file
  elif command -v dnf >/dev/null 2>&1; then
    dnf install -y git tar gzip make gcc python3 python3-pyyaml unzip curl tcpdump ca-certificates file
  elif command -v yum >/dev/null 2>&1; then
    yum install -y git tar gzip make gcc python3 unzip curl tcpdump ca-certificates file || true
    # python3-pyyaml package names vary on older yum hosts; preflight will continue best-effort if unavailable.
    yum install -y python3-pyyaml || true
  else
    warn "No supported package manager found. Skipping OS dependency install."
  fi
}

install_go_if_requested() {
  if [[ "$DO_INSTALL_GO" != true ]]; then
    return 0
  fi
  log "Go install/check"
  need_install=false
  if ! command -v go >/dev/null 2>&1; then
    need_install=true
  else
    # Require go1.25+ for this package path; parse best effort.
    ver="$(go version | awk '{print $3}' | sed 's/^go//')"
    major="${ver%%.*}"
    rest="${ver#*.}"
    minor="${rest%%.*}"
    if [[ "${major:-0}" -lt 1 || "${minor:-0}" -lt 25 ]]; then
      need_install=true
    fi
  fi

  if [[ "$need_install" == true ]]; then
    ./scripts/install_go_1_25_linux_amd64.sh
    export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
  else
    echo "Go already present: $(go version)"
  fi
}

preflight() {
  log "Preflight"
  ./scripts/ec2_preflight.sh "$CONFIG" || true
}

build_collector() {
  if [[ "$DO_BUILD" != true ]]; then
    log "Build skipped"
    [[ -x "$BIN" ]] || fatal "--no-build supplied, but expected binary is missing or not executable: $BIN"
    return 0
  fi
  log "Build / compile"
  export PATH="/usr/local/go/bin:$HOME/go/bin:$PATH"
  ./scripts/build_linux_amd64.sh
  [[ -x "$BIN" ]] || fatal "Build finished but binary missing: $BIN"
}

install_service() {
  if [[ "$DO_INSTALL" != true ]]; then
    log "Install skipped"
    return 0
  fi
  log "Install/register systemd service"
  if [[ "$SKIP_START" == true ]]; then
    SKIP_START=1 ENV_FILE="$ENV_FILE" ./scripts/install_systemd_service.sh "$BIN" "$CONFIG"
  else
    ENV_FILE="$ENV_FILE" ./scripts/install_systemd_service.sh "$BIN" "$CONFIG"
  fi
}

validate_install() {
  if [[ "$DO_VALIDATE" != true ]]; then
    log "Validation skipped"
    return 0
  fi
  log "Validation"
  SERVICE="$SERVICE_NAME" ./validate.sh || true
}

final_summary() {
  log "Done"
  cat <<FINAL
Service:      $SERVICE_NAME
Install dir:  $INSTALL_DIR
Config:       $INSTALL_DIR/config/collector-config.yaml
Env file:     $ENV_FILE
Backup dir:   ${BACKUP_DIR:-n/a}

Useful commands:
  sudo systemctl status $SERVICE_NAME --no-pager
  sudo journalctl -u $SERVICE_NAME -f
  ./validate.sh

Primary SignalFlow check:
A = data('agilent.network.link.qos.bits_per_second', rollup='latest', extrapolation='last_value', maxExtrapolations=2).sum(by=['site.name','link.name','qos.class']).publish(label='Agilent Link QoS bps')
FINAL
}

require_root_for_install
confirm_fresh

log "Agilent Flow2Span EC2 one-command installer"
echo "Root:        $ROOT"
echo "Config:      $CONFIG"
echo "Env file:    $ENV_FILE"
echo "Service:     $SERVICE_NAME"
echo "Fresh mode:  $DO_FRESH"
echo "Install deps: $DO_INSTALL_DEPS"

[[ -f "$CONFIG" ]] || fatal "Config not found: $CONFIG"

if [[ "$DO_FRESH" == true ]]; then
  fresh_cleanup
fi

ensure_env_file
install_os_deps
install_go_if_requested
preflight
build_collector
install_service
validate_install
final_summary
