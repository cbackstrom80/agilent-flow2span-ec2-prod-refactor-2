#!/usr/bin/env bash
set -euo pipefail

# EC2-first build helper. Run from the package root.
# Produces ./dist/netflowotelcol for Linux x86_64 EC2 instances.

if [[ ! -f builder-config.yaml ]]; then
  echo "builder-config.yaml not found. Run this from the project root." >&2
  exit 1
fi

if ! command -v go >/dev/null 2>&1; then
  cat >&2 <<'MSG'
Go is not installed or not on PATH.
Install Go 1.25+ first. Example:
  cd /tmp
  curl -LO https://go.dev/dl/go1.25.0.linux-amd64.tar.gz
  sudo rm -rf /usr/local/go
  sudo tar -C /usr/local -xzf go1.25.0.linux-amd64.tar.gz
  export PATH=/usr/local/go/bin:$HOME/go/bin:$PATH
MSG
  exit 1
fi

mkdir -p dist

echo "Go: $(go version)"
echo "Installing OpenTelemetry Collector builder v0.149.0..."
go install go.opentelemetry.io/collector/cmd/builder@v0.149.0

echo "Building netflowotelcol..."
GOOS=linux GOARCH=amd64 "$(go env GOPATH)/bin/builder" --skip-strict-versioning --config=builder-config.yaml

if [[ -f ./dist/netflowotelcol ]]; then
  chmod +x ./dist/netflowotelcol
  file ./dist/netflowotelcol || true
  ./dist/netflowotelcol --version || true
else
  echo "Build completed, but collector binary was not found in ./dist. Check builder-config.yaml output_path." >&2
  exit 1
fi
