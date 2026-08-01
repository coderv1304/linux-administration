# Linux Administration Scripts

Five bash scripts + one systemd-managed service for common Linux admin tasks,
built as part of a pre-internship DevOps portfolio.

## Scripts

| Script | Purpose |
|---|---|
| `backup.sh` | Archives a directory with timestamp, purges backups older than N days |
| `monitor.sh` | Checks CPU/memory/disk against thresholds, logs warnings |
| `check-dependencies.sh` | Verifies a list of required binaries are installed |
| `user-management.sh` | Add/remove/list Linux users |
| `logs-rotation.sh` | Rotates a log file once it exceeds a size threshold |

## Usage
```bash
./scripts/backup.sh /path/to/source /path/to/backups 7
./scripts/monitor.sh --cpu-threshold 75
./scripts/check-dependencies.sh git docker curl
./scripts/user-management.sh add newuser
./scripts/logs-rotation.sh /var/log/app.log 1024 5
```

## systemd Service
`monitor.sh` runs every 5 minutes via a systemd timer.

```bash
sudo cp systemd/monitor.service systemd/monitor.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now monitor.timer
```

Proof it's running:

![monitor systemd status](docs/systemd-status.png)

## Testing
All scripts pass `shellcheck` with no warnings. Manually tested for:
- Correct backup creation and retention pruning
- Threshold detection accuracy
- Missing dependency detection
- User creation/removal/listing
- Log rotation and archive retention

## Author
Varun Nair — [GitHub](https://github.com/coderv1304)
