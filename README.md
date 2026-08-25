# homelab-k3s 🏠

Cluster Kubernetes hautement disponible sur 2 laptops, administrable à distance depuis n'importe où, sans ouvrir le moindre port sur la box.

> Contexte : infra auto-hébergée chez mes parents avant un an d'études à l'étranger (2026-2027). Objectif : résiliente aux coupures courant/pannes, données répliquées, accès distant sécurisé.

## Architecture

```
                MOI (n'importe où, PC/tel avec Tailscale)
                              │ Internet chiffré (WireGuard)
                       TAILSCALE MESH VPN (100.x.y.z)
                              │
        Box FAI — AUCUN port ouvert, aucun NAT rule
                              │ Wi-Fi
        ┌─────────────────────┴─────────────────────┐
        │              RÉSEAU LOCAL                 │
        │                                           │
        │   k3s-1 (server) ◄──► k3s-2 (server)     │
        │   ── cluster k3s HA, flannel sur          │
        │      l'interface tailscale0 ──            │
        │   ── Longhorn : données répliquées x2 ──  │
        │                                           │
        │   Apps : Nextcloud, Paperless-ngx,        │
        │   Kavita, Uptime Kuma                     │
        │   HTTPS : *.tailnet.ts.net (certs LE      │
        │   auto via l'operator Tailscale)          │
        └───────────────────────────────────────────┘
```

## Choix techniques (et pourquoi)

| Choix | Pourquoi | Alternes rejetés |
|---|---|---|
| **k3s** (2 servers `--cluster-init`) | API Kubernetes standard, très léger, parfait à cette échelle | kubeadm (5x plus d'admin), Docker Swarm (mort) |
| **Tailscale** (`--ssh`) | Accès distant sans aucun port ouvert, mesh WireGuard | WireGuard pur (exige endpoint public), ZeroTier |
| **Longhorn** (réplication 2) | Données dupliquées sur les 2 nodes, snapshots automatiques | local-path (collé à 1 node), Ceph (overkill) |
| **Tailscale Kubernetes Operator** | HTTPS automatique avec vrais certs LE sur `*.tailnet.ts.net` | achat de domaine + cert-manager DNS-01 |
| **Wi-Fi uniquement** | contrainte du lieu | CPL prévu en amélioration |

## Contenu

```
scripts/
├── 01-durcissement.sh   # mode serveur (jamais de veille) + ufw
├── 02-tailscale.sh      # install + up --ssh
└── 03-k3s.sh            # install cluster 2 servers sur tailscale0
manifests/
├── 10-longhorn-recurringjob.yaml  # snapshots auto 2x/jour
├── 20-nextcloud.yaml
├── 21-paperless.yaml
├── 22-kavita.yaml
└── 23-uptime-kuma.yaml
```

## ⚠️ Secrets

Aucun secret dans ce repo. Les manifests référencent des Secrets Kubernetes à créer à la main :

```bash
kubectl -n nextcloud create secret generic nextcloud-secrets \
  --from-literal=admin-password='<VOTRE_MDP>'
kubectl -n paperless create secret generic paperless-secrets \
  --from-literal=admin-password='<VOTRE_MDP>' \
  --from-literal=secret-key="$(openssl rand -hex 32)"
```

## Pièges rencontrés (valent de l'or)

- **Nextcloud 34** : l'auto-install de l'image Docker ignore SQLite → `occ maintenance:install` manuel. Et après install, la readinessProbe doit envoyer le bon header `Host` (sinon 400 → endpoints vides → 502).
- **Paperless-ngx** : `PAPERLESS_SECRET_KEY` explicite obligatoire + `enableServiceLinks: false` (K8s injecte `PAPERLESS_PORT=tcp://…` qui écrase le port de l'app quand le Service porte le même nom).
- **Kavita** : l'image Docker Hub est morte depuis 2024 → registre réel `ghcr.io/kareadita/kavita`.
- **Longhorn** : le chart hardcode `numberOfReplicas: "3"` dans la StorageClass — sur 2 nodes, patcher la ConfigMap `longhorn-storageclass` puis supprimer la SC pour qu'elle soit recréée en 2.
- **etcd 2 servers** : nombre pair = un node down → API indisponible ~5 min (les apps continuent). Un 3e membre etcd est prévu.

## Licence

MIT — faites ce que vous voulez, créez pas de SPOF.
