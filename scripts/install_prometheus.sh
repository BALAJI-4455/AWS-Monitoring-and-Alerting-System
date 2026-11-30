#!/usr/bin/env bash
set -euo pipefail

# Installs Prometheus and configures it to scrape Node Exporter on this host.
if [[ "${EUID}" -ne 0 ]]; then
  echo "Run with sudo: sudo $0"
  exit 1
fi

apt-get update
apt-get install -y curl jq tar

ARCH="$(dpkg --print-architecture)"
case "$ARCH" in
  amd64) GOARCH="amd64" ;;
  arm64) GOARCH="arm64" ;;
  *)
    echo "Unsupported architecture: $ARCH"
    exit 1
    ;;
esac

VERSION="$(curl -fsSL https://api.github.com/repos/prometheus/prometheus/releases/latest | jq -r '.tag_name | ltrimstr("v")')"
if [[ -z "$VERSION" || "$VERSION" == "null" ]]; then
  echo "Could not determine Prometheus version."
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT
ARCHIVE="prometheus-${VERSION}.linux-${GOARCH}.tar.gz"
curl -fL "https://github.com/prometheus/prometheus/releases/download/v${VERSION}/${ARCHIVE}" -o "${TMP_DIR}/${ARCHIVE}"
tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "$TMP_DIR"

id prometheus >/dev/null 2>&1 || useradd --system --no-create-home --shell /usr/sbin/nologin prometheus
install -m 0755 "${TMP_DIR}/prometheus-${VERSION}.linux-${GOARCH}/prometheus" /usr/local/bin/prometheus
install -m 0755 "${TMP_DIR}/prometheus-${VERSION}.linux-${GOARCH}/promtool" /usr/local/bin/promtool

install -d -o prometheus -g prometheus /etc/prometheus /var/lib/prometheus
install -m 0644 "${TMP_DIR}/prometheus-${VERSION}.linux-${GOARCH}/prometheus.yml" /etc/prometheus/prometheus-default.yml

cat >/etc/prometheus/prometheus.yml <<'YAML'
global:
  scrape_interval: 15s
  evaluation_interval: 15s

scrape_configs:
  - job_name: "prometheus"
    static_configs:
      - targets: ["localhost:9090"]

  - job_name: "node_exporter"
    static_configs:
      # For Node Exporter on the same EC2 instance.
      - targets: ["localhost:9100"]
YAML

chown -R prometheus:prometheus /etc/prometheus /var/lib/prometheus

cat >/etc/systemd/system/prometheus.service <<'SERVICE'
[Unit]
Description=Prometheus Monitoring
Wants=network-online.target
After=network-online.target

[Service]
User=prometheus
Group=prometheus
Type=simple
ExecStart=/usr/local/bin/prometheus \
  --config.file=/etc/prometheus/prometheus.yml \
  --storage.tsdb.path=/var/lib/prometheus \
  --web.listen-address=0.0.0.0:9090
Restart=on-failure

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable --now prometheus
systemctl --no-pager --full status prometheus
echo "Prometheus installed. Open http://EC2-PUBLIC-IP:9090"
