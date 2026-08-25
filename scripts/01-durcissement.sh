#!/usr/bin/env bash
# 01-durcissement.sh — mode serveur + pare-feu (à lancer sur chaque node)
set -euo pipefail

# --- Mode serveur : jamais de veille, capot fermé OK ---
sudo mkdir -p /etc/systemd/logind.conf.d
sudo tee /etc/systemd/logind.conf.d/99-server.conf > /dev/null <<'EOF'
[Login]
HandleLidSwitch=ignore
HandleLidSwitchExternalPower=ignore
HandleLidSwitchDocked=ignore
EOF
sudo systemctl restart systemd-logind
sudo systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target

# --- Pare-feu : LAN = SSH uniquement, tout le reste passe par Tailscale ---
sudo ufw allow OpenSSH
sudo ufw allow in on tailscale0
sudo ufw allow 41641/udp comment 'tailscale direct'
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw --force enable
sudo ufw status verbose

# --- BIOS (manuel) : Restore on AC Power Loss → Power On (coupure courant = reboot auto) ---
echo "Pensez à vérifier dans le BIOS : Restore on AC Power Loss -> Power On"
