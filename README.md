# 🔐 Cipher-Watch - Enterprise DevSecOps Platform

Production-grade platform for infrastructure automation, security monitoring, and encrypted backup management.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)
[![Status](https://img.shields.io/badge/Status-Production%20Ready-green?style=flat-square)](#)
[![DevSecOps](https://img.shields.io/badge/DevSecOps-Certified-purple?style=flat-square)](#)

---

## 🎯 Platform Overview & Roadmap

Cipher-Watch demonstrates a security-first DevOps lifecycle spanning local administration, containerization, cloud infrastructure, and custom tooling.

| Module | Core Deliverables | Status |
| :--- | :--- | :--- |
| **Project 1: Linux Core Scripts** | AES-256 backup, statistical anomaly detection, user management, log rotation | ✅ Complete |
| **Project 2: Docker Containerization** | Multi-stage builds (~150MB), non-root execution, health checks, Docker Compose | ✅ Production Ready |
| **Project 3: Kubernetes Orchestration**| Multi-cluster deployments, Helm charts, ArgoCD GitOps, auto-scaling | 📅 October 2026 |
| **Project 4: Terraform & AWS** | Infrastructure as Code, VPC, EKS, RDS, S3 multi-region deployment | 📅 November 2026 |
| **Projects 5-6: Go DevOps Tools** | `awslister` (AWS resource management) & `logmux` (log aggregation engine) | 📅 December 2026 |

---

## 📊 Architecture Overview



```

┌─────────────────────────────────────────────────────────┐

│            Cipher-Watch Platform (Status)               │

├─────────────────────────────────────────────────────────┤

│                                                         │

│  ┌──────────────────────────────────────────────────┐  │

│  │  Project 1: Linux Scripts (Complete ✅)          │  │

│  │  ├─ Backup Service (AES-256)                     │  │

│  │  ├─ Monitor Service (Anomaly Detection)          │  │

│  │  └─ Admin Tools (User Mgmt, Log Rotation)        │  │

│  └──────────────────────────────────────────────────┘  │

│           ↓                                             │

│  ┌──────────────────────────────────────────────────┐  │

│  │  Project 2: Docker (Complete ✅ NEW!)            │  │

│  │  ├─ Backup Container (Non-root, UID 1000)       │  │

│  │  ├─ Monitor Container (Health Checks)            │  │

│  │  └─ Docker Compose Orchestration                 │  │

│  └──────────────────────────────────────────────────┘  │

│           ↓                                             │

│  ┌──────────────────────────────────────────────────┐  │

│  │  Project 3: Kubernetes (Coming October 📅)      │  │

│  │  ├─ Deployments & StatefulSets                   │  │

│  │  ├─ Services & Ingress                           │  │

│  │  ├─ ConfigMaps & Secrets                         │  │

│  │  └─ HPA & RBAC                                   │  │

│  └──────────────────────────────────────────────────┘  │

│           ↓                                             │

│  ┌──────────────────────────────────────────────────┐  │

│  │  Project 4: Terraform (Coming November 📅)      │  │

│  │  ├─ AWS VPC & Networking                         │  │

│  │  ├─ EC2 & EKS Clusters                           │  │

│  │  ├─ RDS & S3 Storage                             │  │

│  │  └─ Multi-Region Deployment                      │  │

│  └──────────────────────────────────────────────────┘  │

│           ↓                                             │

│  ┌──────────────────────────────────────────────────┐  │

│  │  Projects 5-6: Go Tools (Coming December 📅)    │  │

│  │  ├─ awslister (AWS Resource Management)          │  │

│  │  └─ logmux (Log Aggregation)                     │  │

│  └──────────────────────────────────────────────────┘  │

│                                                         │

└─────────────────────────────────────────────────────────┘

```



## ✨ Project 2 Features (Docker Containerization)

* **Production-Hardened Security:** Runs strictly non-root (`UID 1000` backup / `UID 1001` monitor) with read-only root filesystems and `no-new-privileges` flags.
* **Optimized Image Footprint:** Multi-stage builds yield lightweight images (~140MB–150MB).
* **Automated Health Checking:** Integrated Docker native `HEALTHCHECK` scripts running every 30 seconds with automatic restart triggers.
* **Developer Workflows:** Single-command local environment lifecycle via `docker-compose.yml` and `Makefile`.

---

## 🚀 Quick Start (Docker Setup)

### Prerequisites
- Docker Engine & Docker Compose
- Git

### 1. Build and Run

```bash
# Clone repository
git clone [https://github.com/coderv1304/cipher-watch.git](https://github.com/coderv1304/cipher-watch.git)
cd cipher-watch/project-2-docker

# Configure environment secrets
cp .env.example .env
# Edit .env to set your custom ENCRYPTION_PASSWORD

# Build and launch stack
make build
make up
2. Operational Commands
Bash
# View combined service logs
make logs

# View specific service logs
make logs-backup
make logs-monitor

# Stop and clean up resources
make down
make clean
🔒 Security & Observability Features
Encryption at Rest: AES-256 encryption via OpenSSL using PBKDF2 key derivation (10,000 iterations).

Data Verification: SHA-256 hash generation and automated restore validation before concluding backups.

Statistical Monitoring: Anomaly detection calculated via standard 2-sigma deviation thresholding saved to historical CSV tracking.

Log Management: Structured JSON logging configured with maximum 10MB rotation limits across 5 retention files.

📂 Project Directory Structure
project-2-docker/
├── backup-image/
│   ├── Dockerfile            # Multi-stage build, non-root user (UID 1000)
│   ├── entrypoint.sh         # Lifecycle and encryption management
│   └── health/
│       └── health-check.sh   # Health verification script
├── monitor-image/
│   ├── Dockerfile            # Anomaly detection container (UID 1001)
│   ├── entrypoint.sh         # Continuous tracking loop
│   └── health/
│       └── health-check.sh   # Metric collection health check
├── docker-compose.yml        # Multi-container orchestration
├── Makefile                  # Build and deployment shortcuts
└── .env.example              # Environment secret template
👤 Author
Varun Nair - DevOps & Platform Engineer

GitHub: @coderv1304

Email: coderv1304@gmail.com

LinkedIn: varun-nair-devops

📄 License
Distributed under the MIT License. See LICENSE for details.
