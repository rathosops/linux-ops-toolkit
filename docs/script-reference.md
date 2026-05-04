# Script reference

This document describes the scripts available in `linux-ops-toolkit`, their purpose, expected arguments, exit codes and common usage examples.

The toolkit follows a simple operational convention:

| Exit code | Status | Meaning |
|---:|---|---|
| 0 | OK | The check completed successfully and no relevant issue was found. |
| 1 | WARNING | The check completed but found something that may require attention. |
| 2 | CRITICAL | The check found a critical condition. Currently used by log analysis when critical patterns are detected. |
| 3 | UNKNOWN | Invalid usage, missing dependency, inaccessible file, missing command, or unsupported environment. |

All scripts support:

```bash
-h
--help
```

## `check-disk.sh`

Checks filesystem usage with `df` and compares each mount point against a configurable threshold.

### Usage

```bash
./scripts/check-disk.sh [--threshold PERCENT]
```

### Examples

```bash
./scripts/check-disk.sh
./scripts/check-disk.sh --threshold 90
./scripts/check-disk.sh -t 75
```

### Dependencies

- `df`
- `awk`
- `sort`

### Operational use

Use this script when a server is slow, an application cannot write files, logs stop rotating, or a deployment fails because there is not enough disk space.

---

## `check-memory.sh`

Checks memory usage using `free -m` and compares used memory against a configurable percentage threshold.

### Usage

```bash
./scripts/check-memory.sh [--threshold PERCENT]
```

### Examples

```bash
./scripts/check-memory.sh
./scripts/check-memory.sh --threshold 85
./scripts/check-memory.sh -t 90
```

### Dependencies

- `free`
- `awk`

### Operational use

Use this script when investigating slow services, out-of-memory errors, unexpected restarts, or high resource usage after a deployment.

---

## `check-cpu.sh`

Checks CPU load average and compares the 1-minute load average against the number of CPU cores multiplied by a configurable multiplier.

### Usage

```bash
./scripts/check-cpu.sh [--multiplier NUMBER]
```

### Examples

```bash
./scripts/check-cpu.sh
./scripts/check-cpu.sh --multiplier 1.5
./scripts/check-cpu.sh -m 2
```

### Dependencies

- `awk`
- `nproc`
- `uptime`

### Operational use

Use this script when checking if a host is under CPU pressure or when correlating application latency with server load.

---

## `check-service.sh`

Checks whether a systemd service is active and prints recent journal logs.

### Usage

```bash
./scripts/check-service.sh SERVICE [--logs LINES]
```

### Examples

```bash
./scripts/check-service.sh nginx
./scripts/check-service.sh docker --logs 10
./scripts/check-service.sh ssh -l 20
```

### Dependencies

- `systemctl`
- `journalctl`

### Operational use

Use this script when a web server, worker, database, or agent appears to be stopped or unhealthy.

### Note

This script requires a Linux environment with systemd available. It may return `UNKNOWN` inside minimal containers, WSL environments without systemd, or CI runners without access to system services.

---

## `check-port.sh`

Checks whether a TCP port can be reached from the current machine.

### Usage

```bash
./scripts/check-port.sh HOST PORT [--timeout SECONDS]
```

### Examples

```bash
./scripts/check-port.sh localhost 80
./scripts/check-port.sh database.internal 5432 --timeout 5
./scripts/check-port.sh 10.0.0.15 22 -T 3
```

### Dependencies

- `nc`

### Operational use

Use this script when checking if a service is reachable, if a firewall rule may be blocking traffic, or if a database port is accepting connections.

---

## `check-dns.sh`

Checks DNS resolution for a domain and record type.

### Usage

```bash
./scripts/check-dns.sh DOMAIN [--type RECORD_TYPE]
```

### Examples

```bash
./scripts/check-dns.sh example.com
./scripts/check-dns.sh example.com --type MX
./scripts/check-dns.sh example.com --type TXT
```

### Dependencies

At least one of:

- `dig`
- `host`
- `nslookup`

### Operational use

Use this script when a service cannot be reached by name, after DNS changes, or when validating MX/TXT records for email and domain verification.

---

## `check-http-status.sh`

Checks HTTP status and response time for an HTTP or HTTPS URL.

### Usage

```bash
./scripts/check-http-status.sh URL [--timeout SECONDS]
```

### Examples

```bash
./scripts/check-http-status.sh https://example.com
./scripts/check-http-status.sh https://example.com --timeout 10
./scripts/check-http-status.sh http://localhost:8080/health -T 3
```

### Dependencies

- `curl`
- `awk`

### Operational use

Use this script to validate public endpoints, health checks, reverse proxies, load balancers, and application availability.

---

## `check-ssl-expiration.sh`

Checks the expiration date of a TLS certificate and reports how many days are left.

### Usage

```bash
./scripts/check-ssl-expiration.sh DOMAIN [--port PORT] [--warning-days DAYS] [--timeout SECONDS]
```

### Examples

```bash
./scripts/check-ssl-expiration.sh example.com
./scripts/check-ssl-expiration.sh example.com --warning-days 15
./scripts/check-ssl-expiration.sh internal.example.com --port 8443
```

### Dependencies

- `openssl`
- `date`
- `timeout`

### Operational use

Use this script before certificate expiration causes production downtime or browser errors.

---

## `log-analyzer.sh`

Scans a log file for warning, error and critical patterns, then displays the most repeated lines.

### Usage

```bash
./scripts/log-analyzer.sh LOG_FILE [--top N]
```

### Examples

```bash
./scripts/log-analyzer.sh examples/sample-log.log
./scripts/log-analyzer.sh /var/log/syslog --top 10
./scripts/log-analyzer.sh ./app.log -n 3
```

### Dependencies

- `grep`
- `sort`
- `uniq`
- `head`
- `sed`

### Operational use

Use this script during incident investigation, application debugging, or first-pass analysis of logs before deeper inspection.

---

## `backup-folder.sh`

Creates a compressed `.tar.gz` archive from a source directory into a destination directory.

### Usage

```bash
./scripts/backup-folder.sh SOURCE_DIR DEST_DIR [--dry-run]
```

### Examples

```bash
./scripts/backup-folder.sh /var/log ./backups
./scripts/backup-folder.sh ./app ./backups --dry-run
```

### Dependencies

- `tar`
- `date`
- `mkdir`
- `basename`

### Operational use

Use this script before changing configuration files, collecting logs for debugging, or preserving a directory before maintenance.
