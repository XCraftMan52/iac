[![Deploy](https://github.com/XCraftMan52/iac/actions/workflows/deploy-docker.yml/badge.svg)](https://github.com/XCraftMan52/iac/actions/workflows/deploy-docker.yml)
[![Renovate](https://img.shields.io/badge/Renovate-enabled-black?logo=renovate&logoColor=blue)](https://github.com/XCraftMan52/iac/issues?q=is%3Aissue+is%3Aopen+Dependency+Dashboard)

<div align="center">

# iac

My homelab infrastructure, defined in code.

</div>

---

<div align="center">

| Hypervisor | OS | Tools | Networking | Automation |
| ---------- | -- | ----- | ---------- | ---------- |
| [![Proxmox](https://img.shields.io/badge/-Proxmox-black?logo=proxmox)](https://www.proxmox.com) | [![Talos](https://img.shields.io/badge/Talos-black?logo=talos)](https://www.talos.dev/) [![Ubuntu](https://img.shields.io/badge/Ubuntu-black?logo=ubuntu&logoColor=red)](https://ubuntu.com/) | [![Docker](https://img.shields.io/badge/-Docker-black?logo=docker)](https://www.docker.com/) [![Kubernetes](https://img.shields.io/badge/-Kubernetes-black?logo=kubernetes)](https://kubernetes.io/) [![OpenTofu](https://img.shields.io/badge/-OpenTofu-black?logo=opentofu)](https://opentofu.org/) [![Ansible](https://img.shields.io/badge/-Ansible-black?logo=ansible&logoColor=red)](https://www.ansible.com/) [![Flux](https://img.shields.io/badge/-Flux-black?logo=flux)](https://fluxcd.io/) [![Infisical](https://img.shields.io/badge/-Infisical-black?logo=infisical)](https://infisical.com/) | [![Cloudflare](https://img.shields.io/badge/-Cloudflare-black?logo=cloudflare)](https://www.cloudflare.com/) [![Traefik](https://img.shields.io/badge/-Traefik-black?logo=traefikproxy)](https://traefik.io/) [![Tailscale](https://img.shields.io/badge/-Tailscale-black?logo=tailscale)](https://tailscale.com/) | [![Actions](https://img.shields.io/badge/-Actions-black?logo=github&logoColor=white)](https://github.com/features/actions) [![Renovate](https://img.shields.io/badge/-Renovate-black?logo=renovate&logoColor=blue)](https://github.com/renovatebot/renovate) |

</div>

## 📖 **Overview**

This repository contains the IaC ([Infrastructure as Code](https://en.wikipedia.org/wiki/Infrastructure_as_code)) configuration for my homelab.

The homelab runs in three places: a **cloud VPS** for public-facing services, a **Proxmox** host at home running Docker VMs and a [Talos](https://www.talos.dev/) Kubernetes cluster, and **Raspberry Pis** for network services. Docker Compose runs most workloads today, while Kubernetes is where things are heading, except for GPU workloads that stay on Docker.

Everything that can be is defined here and deployed by automation:

- **[Docker deploy workflow](.github/workflows/deploy-docker.yml)** detects which services changed on `main`, connects to each host over [Tailscale](https://tailscale.com/), writes the service's `.env` from [Infisical](https://infisical.com/) and runs `docker compose up` with [Ansible](./ansible).
- **[Ansible](./ansible)** bootstraps new hosts: Docker, a read-only deploy key for this repo, SSH keys, data directories and kernel settings.
- **[OpenTofu](./terraform)** creates the Proxmox VMs, including the GPU passthrough VM.
- **[Flux](https://fluxcd.io/)** keeps the Kubernetes cluster in sync with [`kubernetes/`](./kubernetes); the Talos nodes are defined with [talhelper](https://github.com/budimanjojo/talhelper) in [`talos/`](./talos).
- **[Renovate](https://github.com/renovatebot/renovate)** (self-hosted) keeps every image pinned and up to date. Updates to images I build myself go straight to `main`; everything else comes as a PR.

### 🔒 **Security & Networking**

Secrets live in a self-hosted **[Infisical](https://infisical.com/)** instance and never touch git: each deploy pulls them into a `.env` on the host.

**[Cloudflare](https://www.cloudflare.com/)** handles DNS. [Traefik](https://traefik.io/) gets certificates through Cloudflare DNS challenges, and [cf-companion](https://github.com/tiredofit/docker-traefik-cloudflare-companion) creates DNS records from Traefik labels. **[Tailscale](https://tailscale.com/)** connects GitHub Actions and the VPS to the home network without opening ports.

At home, **[Technitium DNS](https://technitium.com/dns/)** on the Raspberry Pis handles internal DNS and ad blocking, and the network is split into VLANs (servers, IoT, show lights). The Docker API is only reached through a read-only [socket proxy](https://github.com/Tecnativa/docker-socket-proxy), and passwords live in [Vaultwarden](https://github.com/dani-garcia/vaultwarden).

### 📊 **Monitoring & Observability**

- **Prometheus**: metrics collection and alerting
- **Loki**: centralized logging
- **Grafana Alloy**: ships metrics and logs from every host
- **Grafana**: dashboards and visualization
- **Uptime Kuma**: availability monitoring

### 🤖 **AI**

AI runs locally on an **RX 7600 XT** (16GB) passed through to its own VM, so a GPU fault can't take down the rest of the Docker stack.

- **[Ollama](https://ollama.com/)** (ROCm) serves local models.
- **[Open WebUI](https://github.com/open-webui/open-webui)** for chat.
- **[Immich](https://immich.app/)** machine learning (faces, smart search, OCR) runs on the GPU.
- **[Hermes Agent](https://hermes-agent.nousresearch.com/)** is an always-on personal agent over Telegram, using Ollama first and Claude as a fallback.

### ☁️ **Cloud Dependencies**

I self-host what I can, but some things still rely on the cloud.

| Service | Use | Cost |
| ------- | --- | ---- |
| [Cloudflare](https://www.cloudflare.com/) | Domains, DNS, WAF | Free |
| [GitHub](https://github.com/) | Hosting this repo and deployments | Free |
| [Tailscale](https://tailscale.com/) | Connecting CI, the VPS and home | Free |
| VPS | Public-facing services | |
| [Anthropic](https://www.anthropic.com/) | Claude fallback for Hermes | Pay per use |

## 📁 **Repository Structure**

```
iac/
├── ansible/      # host bootstrap, inventory and deploy playbooks
├── docker/       # one folder per host, one Compose stack per service
│   ├── vps/
│   ├── docker-1/ # general Docker VM
│   ├── docker-2/ # GPU VM
│   ├── rpi5-01/
│   └── rpi5-02/
├── kubernetes/   # Flux: clusters, infrastructure and apps
├── talos/        # Talos node config (talhelper)
└── terraform/    # OpenTofu: Proxmox VMs
```

## 🖥️ **Hardware**

<details open>
  <summary><strong>Servers</strong></summary>

| Name | Device | Purpose |
| ---- | ------ | ------- |
| **adams** | Custom, AMD Ryzen (B550), 64GB DDR4, RX 7600 XT 16GB | Proxmox host |
| **docker-1** | VM on adams | Traefik, Immich, Jellyfin, Open WebUI, Home Assistant, Hermes |
| **docker-2** | VM on adams, GPU passthrough | Ollama, Immich ML |
| **Talos** | 3 VMs on adams (4 cores, 8GB each) | Kubernetes cluster |
| **rpi5-01** | Raspberry Pi 5 | Technitium DNS (primary) |
| **rpi5-02** | Raspberry Pi 5 | Technitium DNS (secondary) |
| **rpi4-01** | Raspberry Pi 4 | Falcon Player for the Christmas light show |
| **NAS** | Synology, 20TB | Media and backups |
| **VPS** | Cloud VPS | Public-facing services |

</details>
