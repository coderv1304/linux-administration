# 🐧 Linux Administration Scripts

<p align="center">
  <img src="https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnubash&logoColor=white" alt="Bash">
  <img src="https://img.shields.io/badge/OS-Ubuntu-E95420?logo=ubuntu&logoColor=white" alt="Ubuntu">
  <img src="https://img.shields.io/badge/Linted-ShellCheck-informational" alt="ShellCheck">
  <img src="https://img.shields.io/badge/Automation-systemd-yellow" alt="systemd">
  <img src="https://img.shields.io/badge/License-MIT-blue" alt="License">
</p>

<p align="center">
  Five production-style bash scripts + a systemd-managed service for common Linux
  administration tasks — encrypted backups, resource monitoring with anomaly
  detection, dependency checks, user management, and log rotation.
</p>

<p align="center">
  Built as part of a pre-internship DevOps portfolio, running on Ubuntu inside VMware Workstation Pro.
</p>

---

## 📑 Table of Contents

- [Overview](#-overview)
- [Scripts at a Glance](#-scripts-at-a-glance)
- [Quick Start](#-quick-start)
- [backup.sh — Encrypted, Self-Testing Backups](#-backupsh--encrypted-self-testing-backups)
- [monitor.sh — Resource Monitor with Anomaly Detection](#-monitorsh--resource-monitor-with-anomaly-detection)
- [check-dependencies.sh](#-check-dependenciessh)
- [user-management.sh](#-user-managementsh)
- [logs-rotation.sh](#-logs-rotationsh)
- [Running monitor.sh on a Timer (systemd)](#️-running-monitorsh-on-a-timer-systemd)
- [Testing](#-testing)
- [Project Structure](#-project-structure)
- [Author](#-author)

---

## 🔎 Overview

Every script here follows the same principles: `set -euo pipefail` for safety,
clear usage/help text, timestamped logging with a `/tmp` fallback when
`/var/log` isn't writable, and no silent failures. They're meant to be read,
not just run.

## 🧩 Scripts at a Glance

| Script | What it does |
| --- | --- |
| 🔐 `backup.sh` | AES-256 encrypted backups, SHA-256 integrity checks, automatic restore testing, retention cleanup, full logging |
| 📊 `monitor.sh` | Watches CPU / memory / disk, detects anomalies against rolling history, alerts on threshold breach, tracks trends in a CSV |
| ✅ `check-dependencies.sh` | Verifies a list of required binaries are installed before a task runs |
| 👤 `user-management.sh` | Add / remove / list Linux users, with every action written to an audit log |
| 🔄 `logs-rotation.sh` | Rotates a log file past a size threshold, compresses it, and prunes old archives |

## 🚀 Quick Start

```bash
git clone git@github.com:coderv1304/linux-administration.git
cd linux-administration
chmod +x scripts/*.sh
```

```bash
# 🔐 Backup — encrypts, verifies, and self-tests the restore
BACKUP_PASSPHRASE='your-passphrase' ./scripts/backup.sh -s /path/to/source -d /path/to/backups -r 7

# 📊 Monitor — single-pass check, meant to be run on a timer
./scripts/monitor.sh --cpu-threshold 80 --mem-threshold 80 --disk-threshold 85

# ✅ Dependency check
./scripts/check-dependencies.sh git docker curl

# 👤 User management
sudo ./scripts/user-management.sh add newuser
sudo ./scripts/user-management.sh remove newuser
./scripts/user-management.sh list

# 🔄 Log rotation
./scripts/logs-rotation.sh /var/log/app.log 1024 5
```

---

## 🔐 backup.sh — Encrypted, Self-Testing Backups

| Feature | Detail |
| --- | --- |
| **Encryption** | AES-256-CBC via `openssl enc`, PBKDF2 key derivation (100,000 iterations) |
| **Integrity** | Generates a `.sha256` checksum for every backup and verifies it immediately |
| **Restore test** | Automatically decrypts into a temp directory, extracts, and compares restored file count vs. source before declaring success |
| **Retention** | Deletes encrypted backups (and checksums) older than `-r` days |
| **Logging** | Timestamped, written to `/var/log/backup-sh/backup.log` (falls back to `/tmp/backup-sh.log`) |

<details>
<summary><b>Full flag reference</b></summary>

```
Usage: backup.sh -s SOURCE_DIR -d BACKUP_DIR [-r RETENTION_DAYS]

  -s SOURCE_DIR       Directory to back up (required)
  -d BACKUP_DIR       Directory to store backups in (required)
  -r RETENTION_DAYS   Delete backups older than this many days (default: 7)
  -h                  Show this help message

Environment:
  BACKUP_PASSPHRASE   Passphrase for AES-256 encryption. If not set, you
                       will be prompted interactively (input hidden).
```

</details>

## 📊 monitor.sh — Resource Monitor with Anomaly Detection

| Feature | Detail |
| --- | --- |
| **Metrics** | CPU from `/proc/stat`, memory from `free`, disk from `df` |
| **Anomaly detection** | Keeps a rolling history in `history.csv` and flags a reading if it deviates more than 2 standard deviations from the recent mean — separate from fixed thresholds |
| **Threshold alerts** | Logs an `ALERT` line whenever CPU / memory / disk exceed the configured percentages |
| **Trend tracking** | Every run appends a CSV row (`timestamp,cpu_pct,mem_pct,disk_pct`) for later graphing/analysis |
| **Storage** | `/var/log/monitor-sh/` when writable, otherwise falls back to `/tmp/monitor-sh/` automatically |

## ✅ check-dependencies.sh

Verifies a list of required binaries exist on `PATH` before a task depends
on them — pass any number of binary names as arguments.

```bash
./scripts/check-dependencies.sh git docker curl openssl
```

## 👤 user-management.sh

Add, remove, and list Linux users, with every action recorded to an audit
log (`/var/log/user-management-sh/audit.log`) including the executing user,
timestamp, action, and result.

```bash
sudo ./scripts/user-management.sh add newuser
sudo ./scripts/user-management.sh remove newuser
./scripts/user-management.sh list
```

## 🔄 logs-rotation.sh

Rotates a log file once it exceeds a size threshold (KB), gzip-compresses
the rotated copy, and prunes archives beyond a configured retention count.

```bash
./scripts/logs-rotation.sh /var/log/app.log 1024 5
#                           ^log file      ^KB   ^archives to keep
```

---

## ⏱️ Running monitor.sh on a Timer (systemd)

`monitor.sh` is designed to run every 5 minutes via a systemd timer:

```bash
sudo mkdir -p /opt/linux-administration
sudo cp -r scripts /opt/linux-administration/
sudo cp systemd/monitor.service systemd/monitor.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now monitor.timer
```

Check it's running:

```bash
systemctl status monitor.timer
systemctl list-timers monitor.timer
journalctl -u monitor.service --since "1 hour ago"
```

## 🧪 Testing

All scripts pass `shellcheck` with no warnings (only an informational
SC2329 note on `backup.sh`'s trap-invoked `cleanup_tmp`, which is expected
and suppressed with a directive). Manually verified:

- ✅ Encrypted backup creation → checksum verification → successful restore-test round trip
- ✅ Backup retention pruning of old archives
- ✅ CPU / memory / disk threshold alerting and rolling-window anomaly detection
- ✅ Missing dependency detection
- ✅ User creation / removal / listing with audit log entries
- ✅ Log rotation at a size threshold and archive retention pruning
- ✅ Fallback logging paths when running as a non-root user

## 📁 Project Structure

```
linux-administration/
├── scripts/
│   ├── backup.sh
│   ├── monitor.sh
│   ├── check-dependencies.sh
│   ├── user-management.sh
│   └── logs-rotation.sh
├── systemd/
│   ├── monitor.service
│   └── monitor.timer
└── docs/
    └── systemd-status.png
```

## 👨‍💻 Author

**Varun Nair** — [GitHub @coderv1304](https://github.com/coderv1304)

