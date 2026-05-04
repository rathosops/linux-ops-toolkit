# Examples

This folder contains sample files and expected outputs for `linux-ops-toolkit`.

## Contents

```text
examples/
├── README.md
├── commands.md
├── sample-log.log
├── sample-app/
│   ├── config/
│   │   └── app.conf
│   └── data/
│       └── users.txt
└── outputs/
    ├── backup-folder.txt
    ├── check-cpu.txt
    ├── check-disk.txt
    ├── check-dns.txt
    ├── check-http-status.txt
    ├── check-memory.txt
    ├── check-port.txt
    ├── check-service.txt
    ├── check-ssl-expiration.txt
    └── log-analyzer.txt
```

## How to use

Run commands from the repository root.

```bash
./scripts/log-analyzer.sh examples/sample-log.log --top 5
./scripts/backup-folder.sh examples/sample-app ./backups --dry-run
```

The `outputs/` directory contains realistic examples of what each script prints.
