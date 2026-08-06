# Linux Administration Scripts

Five bash scripts + one systemd-managed service for common Linux admin tasks,
built as part of a pre-internship DevOps portfolio.

## Scripts

| Script                  | Purpose                                                                                          |
| ----------------------- | ------------------------------------------------------------------------------------------------- |
| `backup.sh`             | Creates AES-256 encrypted backups, verifies with SHA-256 checksums, tests automatic restore, prunes old backups, logs everything |
| `monitor.sh`            | Watches CPU/memory/disk usage, detects anomalies vs. rolling history, alerts on threshold breach, tracks trends over time |
| `check-dependencies.sh` | Verifies a list of required binaries are installed                                               |
| `user-management.sh`    | Add/remove/list Linux users, with an audit log of every action                                    |
| `logs-rotation.sh`      | Rotates a log file once it exceeds a size threshold, archives and retains N copies                |

## Usage

```bash
# Backup: encrypts, verifies, and self-tests the restore
BACKUP_PASSPHRASE='your-passphrase' ./scripts/backup.sh -s /path/to/source -d /path/to/backups -r 7

# Monitor: single-pass check, meant to be run on a timer
./scripts/monitor.sh --cpu-threshold 80 --mem-threshold 80 --disk-threshold 85

# Dependency check
./scripts/check-dependencies.sh git docker curl

# User management
sudo ./scripts/user-management.sh add newuser
sudo ./scripts/user-management.sh remove newuser
./scripts/user-management.sh list

# Log rotation
./scripts/logs-rotation.sh /var/log/app.log 1024 5
```

## backup.sh details

- **Encryption**: AES-256-CBC via `openssl enc`, PBKDF2 key derivation (100,000 iterations).
- **Integrity**: generates a `.sha256` checksum file for every backup and verifies it immediately.
- **Restore test**: automatically decrypts the backup into a temp directory, extracts it, and
  compares the restored file count against the source before declaring success.
- **Retention**: deletes encrypted backups (and their checksums) older than `-r` days.
- **Logging**: every step is timestamped and written to `/var/log/backup-sh/backup.log`
  (falls back to `/tmp/backup-sh.log` if that directory isn't writable).

## monitor.sh details

- Samples CPU usage from `/proc/stat`, memory from `free`, and disk usage from `df`.
- **Anomaly detection**: keeps a rolling history (`/var/log/monitor-sh/history.csv`) and flags
  a reading as anomalous if it deviates more than 2 standard deviations from the recent rolling
  mean — this is separate from, and in addition to, the fixed alert thresholds.
- **Threshold alerts**: logs an `ALERT` line if CPU/memory/disk exceed the configured percentages.
- **Trend tracking**: every run appends a CSV row (`timestamp,cpu_pct,mem_pct,disk_pct`) so usage
  can be graphed or analyzed over time.

## systemd Service

`monitor.sh` runs every 5 minutes via a systemd timer.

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

## Testing

All scripts pass `shellcheck` with no warnings (only informational SC2317 notes on
trap-invoked functions, which is expected). Manually tested for:

- Encrypted backup creation, checksum verification, and successful restore-test round trip
- Backup retention pruning of old archives
- CPU/memory/disk threshold alerting and rolling-window anomaly detection
- Missing dependency detection
- User creation/removal/listing with audit log entries
- Log rotation at a size threshold and archive retention pruning

## Author

Varun Nair — [GitHub](https://github.com/coderv1304)
