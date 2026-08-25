#!/usr/bin/env bash
# 02-tailscale.sh — mesh VPN, base de tout l'accès distant (chaque node + PC admin)
set -euo pipefail

curl -fsSL https://tailscale.com/install.sh | sh
sudo tailscale up --ssh
# → ouvre un lien à valider dans le navigateur (même compte pour toutes les machines)

tailscale ip -4   # noter l'IP 100.x.y.z de la machine
