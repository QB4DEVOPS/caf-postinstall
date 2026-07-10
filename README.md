# CAF Post-Install

Post-install automation for **Cisco CAF v1.31.0** standalone labs (`CONTROLLER_TYPE=none`).

Run once after `caf install`, or re-run safely — all steps are idempotent.

**Repository:** [cx-usps-auto/sac-rohosfor-caf-postinstall](https://wwwin-github.cisco.com/cx-usps-auto/sac-rohosfor-caf-postinstall)

## What it fixes

| Step | Fix |
|------|-----|
| TLS certs | Self-signed cert for Traefik + MinIO |
| Traefik | Extract binary, static/dynamic config, systemd service |
| `insecureSkipVerify` | Traefik → MinIO/RADKit backend TLS (stops HTTP 500) |
| Containers | `docker compose up -d` for all CAF services |
| Netascode | `stripprefix` middleware (fixes `/netascode/` 404) |
| Platdocs | `restart: always` (survives reboot) |
| Runner | `pull_policy`, `extra_hosts` in `config.toml` |
| IPv6 netplan | Dual-stack address + default route on the VM |
| IPv6 NDP | Persistent `ip6tables` rules for lab device reachability |
| Dashboard | Deploy landing page from `dashboard/` |
| `/etc/hosts` | Service hostnames on the CAF VM |

**Still manual once:**

- GitLab runner registration (`glrt-...` token from UI)
- GitLab root password change
- Windows `hosts` file on your workstation — see [docs/windows-hosts.md](docs/windows-hosts.md)

## Prerequisites

- Ubuntu 22.04 VM with CAF v1.31.0 installed (`caf install` completed)
- SSH access to the VM (key-based auth recommended)
- Docker running on the VM

## Quick start (from Windows)

```powershell
git clone https://wwwin-github.cisco.com/cx-usps-auto/sac-rohosfor-caf-postinstall.git
cd sac-rohosfor-caf-postinstall
Copy-Item caf.env.example caf.env
# Edit caf.env — set CAF_HOSTNAME and CAF_IP

.\deploy.ps1
```

## Quick start (on the VM)

```bash
git clone https://wwwin-github.cisco.com/cx-usps-auto/sac-rohosfor-caf-postinstall.git
cd sac-rohosfor-caf-postinstall
sudo cp caf.env.example caf.env
sudo nano caf.env
sudo bash install.sh
```

> Example values use [RFC 5737](https://datatracker.ietf.org/doc/html/rfc5737) TEST-NET (`192.0.2.0/24`) and [RFC 3849](https://datatracker.ietf.org/doc/html/rfc3849) documentation IPv6 (`2001:db8::/32`). Replace with your lab addresses in `caf.env`.

## Configuration (`caf.env`)

```bash
CAF_HOSTNAME=caf.example.lab
CAF_IP=192.0.2.54
ENABLE_IPV6_NETPLAN=1
ENABLE_IPV6_NDP=1
ENABLE_DASHBOARD=1
ENABLE_RUNNER_PATCH=1
IPV6_INTERFACE=ens192
IPV6_ADDRESS=2001:db8:acad:1::54/64
IPV6_GATEWAY=2001:db8:acad:1::1
# RADKIT_PASSWORD=...   # optional — fixes RADKit crash loop
```

## After post-install

1. `sudo caf gitlab password` — get GitLab root password
2. Register runner: GitLab → **Admin → CI/CD → Runners → New instance runner**
3. Enable **Run untagged jobs** on the runner
4. Add Windows hosts entries — [docs/windows-hosts.md](docs/windows-hosts.md)
5. IPv6 labs — [docs/ipv6.md](docs/ipv6.md)

## Repository layout

```
├── install.sh              # main script (run on VM as root)
├── deploy.ps1              # copy + run from Windows
├── caf.env.example
├── dashboard/              # CAF landing page (nginx + Traefik)
├── docs/
├── templates/              # Traefik + systemd
├── overlays/               # fixed compose snippets
└── scripts/                # Python/bash helpers
```

## Dashboard

The `dashboard/` directory contains a static landing page served at `https://<CAF_HOSTNAME>/`.
Hostnames and IP in `index.html` and `docker-compose.yml` are rewritten by `install.sh` from `caf.env`.

## Known issues (CAF 1.31.0)

| Issue | Fixed by this repo |
|-------|-------------------|
| Traefik/TLS not installed with `CONTROLLER_TYPE=none` | `install.sh` steps 1–2 |
| MinIO/RADKit HTTP 500 via Traefik | `insecureSkipVerify` transport |
| Netascode 404 at `/netascode/` | stripprefix overlay |
| Platdocs does not survive reboot | `restart: always` patch |
| IPv6 unreachable from CAF server | NDP ip6tables fix + netplan dual-stack |

## Contributing

CX US Public Sector automation team — issues and PRs welcome in this org.
