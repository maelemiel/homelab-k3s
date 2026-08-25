#!/usr/bin/env bash
# 03-k3s.sh — cluster HA 2 servers, réseau cluster entièrement dans Tailscale
# Usage: ./03-k3s.sh <node1|node2> <ip_tailscale_node1> <ip_tailscale_node2>
set -euo pipefail

ROLE="${1:?usage: $0 <node1|node2> <ts_ip1> <ts_ip2>}"
TS_IP1="${2:?ip tailscale du node 1}"
TS_IP2="${3:?ip tailscale du node 2}"

# k3s doit démarrer APRÈS tailscale (l'interface flannel = tailscale0)
sudo mkdir -p /etc/systemd/system/k3s.service.d
sudo tee /etc/systemd/system/k3s.service.d/10-wait-tailscale.conf > /dev/null <<'EOF'
[Unit]
After=tailscaled.service
Wants=tailscaled.service

[Service]
ExecStartPre=/bin/sh -c "until ip link show tailscale0 >/dev/null 2>&1; do sleep 1; done"
EOF

if [ "$ROLE" = "node1" ]; then
  curl -sfL https://get.k3s.io | sudo sh -s - server --cluster-init \
    --flannel-iface=tailscale0 --node-ip="$TS_IP1"
  echo "Token : sudo cat /var/lib/rancher/k3s/server/node-token"
else
  TOKEN="$(sudo cat /var/lib/rancher/k3s/server/node-token 2>/dev/null || true)"
  [ -n "$TOKEN" ] || read -rp "Token du node 1 : " TOKEN
  curl -sfL https://get.k3s.io | sudo sh -s - server \
    --server "https://$TS_IP1:6443" --token="$TOKEN" \
    --flannel-iface=tailscale0 --node-ip="$TS_IP2"
fi

# Wi-Fi : systemd-networkd-wait-online bloque le boot ~4 min — on le désactive
sudo systemctl disable systemd-networkd-wait-online.service 2>/dev/null || true

sudo kubectl get nodes -o wide
