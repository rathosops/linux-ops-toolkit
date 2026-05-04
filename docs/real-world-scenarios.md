# Real-world scenarios

This document shows realistic situations where `linux-ops-toolkit` can be used during Linux operations, support and basic DevOps troubleshooting.

The goal is not to replace monitoring platforms. The goal is to provide small, readable scripts that help operators quickly validate common infrastructure conditions.

## Scenario 1: A server may be running out of disk

### Context

An application starts failing to write logs or upload files. Deployments also start failing with messages related to lack of space.

### Commands

```bash
./scripts/check-disk.sh --threshold 80
make check-disk THRESHOLD=80
```

### What to look for

- Mount points above the configured threshold.
- `/`, `/var`, `/var/log`, or application data volumes with high usage.

### Possible next actions

- Rotate or compress old logs.
- Remove unused deployment artifacts.
- Check large files with `du -sh`.
- Increase disk capacity if the growth is expected.

---

## Scenario 2: A service is not responding

### Context

A web application is unavailable. The first question is whether the service is running.

### Commands

```bash
./scripts/check-service.sh nginx --logs 20
make check-service SERVICE=nginx
```

### What to look for

- `Active state: active` means the service is running.
- `inactive`, `failed`, or `unknown` means attention is required.
- Recent journal logs may show configuration errors, permission errors, or failed dependencies.

### Possible next actions

```bash
sudo systemctl status nginx
sudo journalctl -u nginx -n 50 --no-pager
sudo systemctl restart nginx
```

---

## Scenario 3: A database port may be blocked

### Context

An application cannot connect to a database. The issue could be the database process, firewall, DNS, network routing, or incorrect port.

### Commands

```bash
./scripts/check-port.sh database.internal 5432 --timeout 5
make check-port HOST=database.internal PORT=5432
```

### What to look for

- `Status: OK` means the TCP port is reachable.
- `Status: WARNING` means the port is closed, filtered, or the host is unreachable.

### Possible next actions

- Validate database service status.
- Check security groups or firewall rules.
- Confirm the hostname and port in application configuration.
- Test from the same network where the application runs.

---

## Scenario 4: DNS changed but the application still fails

### Context

A DNS record was changed, but users still report errors. You need to validate resolution quickly.

### Commands

```bash
./scripts/check-dns.sh example.com --type A
./scripts/check-dns.sh example.com --type MX
make check-dns DOMAIN=example.com
```

### What to look for

- Whether the expected record appears.
- Whether the resolver returns no records.
- Whether different machines resolve different answers.

### Possible next actions

- Confirm DNS propagation.
- Validate record type and value.
- Check TTL values.
- Compare public and internal DNS resolvers.

---

## Scenario 5: A public endpoint may be down

### Context

A website or API appears unavailable. You need a quick check of HTTP status and response time.

### Commands

```bash
./scripts/check-http-status.sh https://example.com --timeout 5
make check-http URL=https://example.com
```

### What to look for

- HTTP status in the `2xx` or `3xx` range is considered healthy by this script.
- `4xx` or `5xx` responses return `WARNING`.
- Failed curl output may indicate DNS, TLS, network, timeout, or connection problems.

### Possible next actions

- Check application logs.
- Check reverse proxy logs.
- Check load balancer target health.
- Compare internal and external access.

---

## Scenario 6: SSL certificate may be close to expiration

### Context

A certificate expiration can cause production downtime. This script gives a quick view of how many days are left.

### Commands

```bash
./scripts/check-ssl-expiration.sh example.com --warning-days 30
make check-ssl DOMAIN=example.com
```

### What to look for

- Days left before expiration.
- `WARNING` when the certificate expires within the configured threshold.
- `CRITICAL` when the certificate is already expired.

### Possible next actions

- Renew the certificate.
- Validate the certificate chain.
- Restart or reload the service using the certificate.
- Confirm the correct certificate is being served on the expected port.

---

## Scenario 7: Logs need a first-pass analysis

### Context

An application is unstable and you need a fast summary of obvious warning, error, and critical patterns.

### Commands

```bash
./scripts/log-analyzer.sh examples/sample-log.log --top 5
make analyze-log LOG_FILE=examples/sample-log.log
```

### What to look for

- Critical/fatal/panic count.
- Error/failed/exception count.
- Warning/warn count.
- Repeated log lines that may identify recurring issues.

### Possible next actions

- Inspect exact timestamps around repeated errors.
- Correlate errors with deployments.
- Check service status and dependencies.
- Forward logs to a centralized system for deeper analysis.

---

## Scenario 8: Backup before a risky change

### Context

You need to change a configuration folder and want a quick compressed backup first.

### Commands

```bash
./scripts/backup-folder.sh ./examples/sample-app ./backups
./scripts/backup-folder.sh ./examples/sample-app ./backups --dry-run
make backup SOURCE=./examples/sample-app DEST=./backups
```

### What to look for

- Correct source path.
- Correct destination path.
- Generated `.tar.gz` archive.

### Possible next actions

- Store the backup outside the application directory.
- Keep only recent backups.
- Restore with `tar -xzf` if needed.

---

## Suggested troubleshooting flow

When investigating an issue, start broad and then narrow down:

```bash
./scripts/check-disk.sh
./scripts/check-memory.sh
./scripts/check-cpu.sh
./scripts/check-service.sh nginx --logs 20
./scripts/check-port.sh localhost 80
./scripts/check-http-status.sh http://localhost:80
./scripts/log-analyzer.sh /var/log/nginx/error.log --top 10
```

This sequence checks host resources, service state, network availability, HTTP behavior and logs.
