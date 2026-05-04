# Example commands

Run these commands from the repository root.

## Host checks

```bash
./scripts/check-disk.sh --threshold 80
./scripts/check-memory.sh --threshold 85
./scripts/check-cpu.sh --multiplier 1.5
```

## Service and network checks

```bash
./scripts/check-service.sh nginx --logs 10
./scripts/check-port.sh localhost 80 --timeout 3
./scripts/check-dns.sh example.com --type A
```

## HTTP and TLS checks

```bash
./scripts/check-http-status.sh https://example.com --timeout 5
./scripts/check-ssl-expiration.sh example.com --warning-days 30
```

## Logs and backup

```bash
./scripts/log-analyzer.sh examples/sample-log.log --top 5
./scripts/backup-folder.sh examples/sample-app ./backups --dry-run
./scripts/backup-folder.sh examples/sample-app ./backups
```

## Makefile equivalents

```bash
make check-disk THRESHOLD=80
make check-memory THRESHOLD=85
make check-cpu
make check-service SERVICE=nginx
make check-port HOST=localhost PORT=80
make check-dns DOMAIN=example.com
make check-http URL=https://example.com
make check-ssl DOMAIN=example.com
make analyze-log LOG_FILE=examples/sample-log.log
make backup SOURCE=examples/sample-app DEST=./backups
```
