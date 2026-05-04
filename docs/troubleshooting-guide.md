# Troubleshooting guide

This guide explains how to interpret the output of `linux-ops-toolkit` scripts and what to do after each result.

## Status model

The scripts use a small status model inspired by operational checks:

| Status | Exit code | Meaning |
|---|---:|---|
| OK | 0 | The check passed. |
| WARNING | 1 | The check found something that may require attention. |
| CRITICAL | 2 | The check found a serious issue. |
| UNKNOWN | 3 | The script could not complete because of invalid input, missing dependency, or unsupported environment. |

## How to inspect exit codes

After running a script, inspect the exit code with:

```bash
echo $?
```

Example:

```bash
./scripts/check-http-status.sh https://example.com
echo $?
```

This is useful when integrating the toolkit with CI jobs, cron jobs, Makefile targets, or simple automation wrappers.

---

## Common issue: `UNKNOWN Required command not found`

### Example

```text
[UNKNOWN] Required command not found: curl
```

### Cause

The script depends on a command that is not installed in the current environment.

### Fix

Install the missing dependency using your distribution package manager.

Debian/Ubuntu examples:

```bash
sudo apt-get update
sudo apt-get install -y curl dnsutils netcat-openbsd jq openssl
```

RHEL/CentOS/Fedora examples:

```bash
sudo dnf install -y curl bind-utils nmap-ncat jq openssl
```

---

## Common issue: service check returns `UNKNOWN`

### Example

```text
[UNKNOWN] systemd does not appear to be available in this environment
```

### Cause

The `check-service.sh` script uses `systemctl` and `journalctl`. These commands require a Linux environment with systemd available.

This may fail inside:

- minimal containers;
- CI runners;
- WSL environments without systemd;
- systems using another init system.

### Fix

Run the script on a systemd-based Linux host, or use container-specific commands such as:

```bash
docker ps
docker logs CONTAINER_NAME
```

---

## Common issue: HTTP check returns `WARNING`

### Example

```text
HTTP status:   503
[WARNING] HTTP endpoint returned a non-success status
```

### Possible causes

- Application is down.
- Reverse proxy is misconfigured.
- Backend is unhealthy.
- Load balancer cannot reach the target.
- Maintenance page is being served.

### Next checks

```bash
./scripts/check-service.sh nginx --logs 20
./scripts/check-port.sh localhost 80
./scripts/log-analyzer.sh /var/log/nginx/error.log --top 10
```

---

## Common issue: SSL check warns about expiration

### Example

```text
[WARNING] TLS certificate expires within the warning threshold
```

### Possible causes

- Certificate renewal was not configured.
- Renewal succeeded but the service was not reloaded.
- The wrong certificate is being served.
- You are checking the wrong port or hostname.

### Next checks

```bash
./scripts/check-ssl-expiration.sh example.com --warning-days 30
./scripts/check-http-status.sh https://example.com
```

If using Nginx or Apache, reload the service after renewal:

```bash
sudo systemctl reload nginx
sudo systemctl reload apache2
```

---

## Common issue: DNS check returns no records

### Example

```text
[WARNING] DNS resolution returned no records
```

### Possible causes

- Record does not exist.
- Wrong record type.
- DNS propagation delay.
- Internal-only DNS name queried from the wrong network.
- Resolver configuration issue.

### Next checks

```bash
./scripts/check-dns.sh example.com --type A
./scripts/check-dns.sh example.com --type AAAA
./scripts/check-dns.sh example.com --type MX
```

---

## Common issue: port check returns `WARNING`

### Example

```text
[WARNING] Port is not reachable
```

### Possible causes

- Service is not listening.
- Firewall is blocking the connection.
- Security group or network ACL is blocking the connection.
- Wrong host or port.
- DNS resolved to the wrong address.

### Next checks

```bash
./scripts/check-dns.sh database.internal
./scripts/check-service.sh postgresql
ss -tulpen
```

---

## Common issue: log analyzer returns `CRITICAL`

### Example

```text
[CRITICAL] Critical log patterns found
```

### Cause

The log file contains terms such as `critical`, `fatal`, or `panic`.

### Next checks

- Read the lines around the critical events.
- Check whether the issue started after a deployment.
- Validate service status.
- Check disk, memory and CPU pressure.

Useful commands:

```bash
grep -Ein 'critical|fatal|panic' app.log
./scripts/check-disk.sh
./scripts/check-memory.sh
./scripts/check-cpu.sh
```

---

## Recommended first response during an incident

Run these checks in order:

```bash
./scripts/check-disk.sh --threshold 85
./scripts/check-memory.sh --threshold 85
./scripts/check-cpu.sh --multiplier 1.5
./scripts/check-service.sh nginx --logs 20
./scripts/check-http-status.sh http://localhost:80 --timeout 5
./scripts/log-analyzer.sh /var/log/nginx/error.log --top 10
```

The idea is to quickly answer:

1. Is the host healthy?
2. Is the service running?
3. Is the port reachable?
4. Is HTTP responding?
5. Are logs showing obvious failures?
