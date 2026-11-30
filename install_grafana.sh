#!/usr/bin/env bash
set -euo pipefail

# Installs Grafana from the official APT repository.
if [[ "${EUID}" -ne 0 ]]; then
  echo "Run with sudo: sudo $0"
  exit 1
fi

apt-get update
apt-get install -y apt-transport-https software-properties-common wget gpg

install -d -m 0755 /etc/apt/keyrings
wget -q -O - https://apt.grafana.com/gpg.key | gpg --dearmor --yes -o /etc/apt/keyrings/grafana.gpg
chmod 0644 /etc/apt/keyrings/grafana.gpg

echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" \
  >/etc/apt/sources.list.d/grafana.list

apt-get update
apt-get install -y grafana
systemctl daemon-reload
systemctl enable --now grafana-server
systemctl --no-pager --full status grafana-server

echo "Grafana installed. Open http://EC2-PUBLIC-IP:3000"
echo "Default first-login credentials are usually admin / admin; change the password immediately."
