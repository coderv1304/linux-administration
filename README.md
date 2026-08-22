# 🔐 Cipher-Watch

**A Linux Administration & DevSecOps toolkit — built and tested on Ubuntu inside VMware Workstation 17 Pro.**

Cipher-Watch is a hands-on systems administration and containerization project. It combines a set of production-style Bash automation scripts (running as a `systemd` service) with a fully containerized, security-hardened Docker deployment of the same functionality — demonstrating the same workload managed two different ways: natively on Linux, and inside Docker.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square)](./LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Ubuntu%20(VMware%20Workstation%2017%20Pro)-orange?style=flat-square)](#)
[![Shell](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnu-bash&logoColor=white)](#)
[![Docker](https://img.shields.io/badge/Docker-Containerized-2496ED?style=flat-square&logo=docker&logoColor=white)](#)

---

## 📖 Table of Contents

- [Overview](#-overview)
- [Environment](#-environment)
- [Project Structure](#-project-structure)
- [Project 1 — Linux Core Scripts](#-project-1--linux-core-scripts)
- [Project 2 — Docker Containerization](#-project-2--docker-containerization)
- [Security Highlights](#-security-highlights)
- [Getting Started](#-getting-started)
- [Roadmap](#-roadmap)
- [Author](#-author)
- [License](#-license)

---

## 🎯 Overview

This repository documents a self-driven Linux administration project focused on three core DevOps skills:

1. **Automation** — writing reliable Bash scripts to handle backup, monitoring, and routine admin tasks.
2. **System integration** — wiring those scripts into the OS itself using a `systemd` service, so they run automatically rather than manually.
3. **Containerization** — repackaging the same logic into hardened, minimal Docker images, orchestrated with Docker Compose.

The entire project was developed and tested on a local **Ubuntu virtual machine running under VMware Workstation 17 Pro**, making it a good reference for anyone learning Linux system administration in a safe, disposable VM environment before deploying similar tooling to real infrastructure.

---

## 🖥️ Environment

| Component | Details |
|---|---|
| **Host** | VMware Workstation 17 Pro |
| **Guest OS** | Ubuntu (Linux) |
| **Scripting** | Bash |
| **Service Management** | systemd |
| **Containerization** | Docker & Docker Compose |
| **Encryption** | OpenSSL (AES-256, PBKDF2) |

---

## 📂 Project Structure

```
Cipher-Watch/
├── project-1-scripts/     # Bash automation scripts + systemd service
├── project-2-docker/      # Containerized version of the same tooling
└── README.md
```

---

## 🧰 Project 1 — Linux Core Scripts

A collection of **5 Bash scripts** plus a **systemd service definition**, designed to be run directly on a Linux host for hands-on system administration. Together they cover:

- **Encrypted backups** — archiving and encrypting target data using AES-256 (via OpenSSL) so backups are safe at rest.
- **Anomaly / usage monitoring** — periodically sampling system metrics and flagging unusual behavior.
- **User management** — routine account administration tasks.
- **Log rotation** — keeping log files from growing unbounded, with retention limits.
- **systemd integration** — a unit file that lets these scripts run as a managed background service (start/stop/enable on boot) instead of relying on manual execution or cron alone.

> 📌 *Exact script names and usage flags are documented inline in each script under `project-1-scripts/` — open that folder in the repo for the full breakdown.*

---

## 🐳 Project 2 — Docker Containerization

The second phase of the project takes the backup and monitoring logic and re-implements it as two independent, hardened Docker containers, orchestrated together with Docker Compose.

```
project-2-docker/
├── backup-image/
│   ├── Dockerfile            # Multi-stage build, runs as non-root (UID 1000)
│   ├── entrypoint.sh         # Backup lifecycle + encryption logic
│   └── health/
│       └── health-check.sh   # Container health verification
├── monitor-image/
│   ├── Dockerfile            # Anomaly-detection container, runs as non-root (UID 1001)
│   ├── entrypoint.sh         # Continuous monitoring loop
│   └── health/
│       └── health-check.sh   # Metric-collection health check
├── docker-compose.yml        # Multi-container orchestration
├── Makefile                  # Build/run/clean shortcuts
└── .env.example               # Environment variable template
```

### Features

- **Non-root by design** — the backup container runs as `UID 1000`, the monitor container as `UID 1001`; neither runs as root.
- **Small image footprint** — multi-stage Docker builds keep final images lean (roughly 140–150MB).
- **Built-in health checks** — native Docker `HEALTHCHECK` probes run on a fixed interval so unhealthy containers can be detected and restarted automatically.
- **One-command workflow** — a `Makefile` and `docker-compose.yml` handle the full build → run → teardown lifecycle.

### Running It

```bash
# Clone the repository
git clone https://github.com/coderv1304/Cipher-Watch.git
cd Cipher-Watch/project-2-docker

# Configure environment secrets
cp .env.example .env
# then edit .env and set your own ENCRYPTION_PASSWORD

# Build and launch the stack
make build
make up
```

**Common operations:**

```bash
make logs           # tail logs from all services
make logs-backup     # tail logs from the backup container only
make logs-monitor     # tail logs from the monitor container only

make down            # stop the stack
make clean            # stop and remove containers/volumes
```

---

## 🔒 Security Highlights

- **Encryption at rest** — backups are encrypted with AES-256 via OpenSSL, using PBKDF2 key derivation to harden the passphrase against brute-force attacks.
- **Integrity verification** — SHA-256 hashing is used to verify backup integrity, with restore validation before a backup is considered complete.
- **Least privilege** — both containers run as dedicated non-root users rather than root.
- **Bounded logging** — logs are structured and rotated with defined size and retention limits, preventing disk exhaustion.

---

## 🚀 Getting Started

**Prerequisites**

- A Linux environment (this project was built and tested on Ubuntu inside VMware Workstation 17 Pro — a fresh Ubuntu VM works well if you want to reproduce the setup)
- Bash
- Docker Engine & Docker Compose (for Project 2)
- Git

**Quick path:**

```bash
git clone https://github.com/coderv1304/Cipher-Watch.git
cd Cipher-Watch
```

- To try the native scripts, go into `project-1-scripts/` and review each script's header comments for usage instructions before running it.
- To try the containerized version, follow the [Project 2 instructions above](#running-it).

---

## 🗺️ Roadmap

Planned next steps for extending this project beyond the current VM-based setup:

- [ ] Kubernetes manifests / Helm chart for orchestrating the containers at scale
- [ ] Infrastructure-as-Code (Terraform) for provisioning cloud infrastructure (e.g. AWS)
- [ ] Additional tooling written in Go for resource management and log aggregation

---

## 👤 Author

**Varun Nair** — Linux & DevOps enthusiast

- GitHub: [@coderv1304](https://github.com/coderv1304)
- Email: coderv1304@gmail.com
- LinkedIn: [varun-nair-devops](https://linkedin.com/in/varun-nair-devops)

---

## 📄 License

Distributed under the **MIT License**. See [`LICENSE`](./LICENSE) for details.
