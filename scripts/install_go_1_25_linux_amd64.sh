#!/usr/bin/env bash
set -euo pipefail

VERSION="${GO_VERSION:-1.25.0}"
ARCHIVE="go${VERSION}.linux-amd64.tar.gz"
URL="https://go.dev/dl/${ARCHIVE}"

echo "Installing Go ${VERSION} to /usr/local/go"
cd /tmp
curl -LO "$URL"
sudo rm -rf /usr/local/go
sudo tar -C /usr/local -xzf "$ARCHIVE"
cat <<'MSG'

Add Go to PATH for this shell:
  export PATH=/usr/local/go/bin:$HOME/go/bin:$PATH

For future shells:
  echo 'export PATH=/usr/local/go/bin:$HOME/go/bin:$PATH' >> ~/.bashrc
MSG
/usr/local/go/bin/go version
