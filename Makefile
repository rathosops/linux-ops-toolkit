SHELL := /usr/bin/env bash

# ==============================================================================
# linux-ops-toolkit Makefile
# ------------------------------------------------------------------------------
# Friendly shortcuts for running the Bash scripts from the repository root.
# Defaults are intentionally simple and can be overridden at run time, for example:
#
#   make check-http URL=https://example.com
#   make check-ssl DOMAIN=example.com SSL_WARNING_DAYS=15
# ==============================================================================

SCRIPTS_DIR := scripts
EXAMPLES_DIR := examples
BACKUPS_DIR := backups

THRESHOLD ?= 80
MEMORY_THRESHOLD ?= 85
CPU_MULTIPLIER ?= 1.0

SERVICE ?= nginx
SERVICE_LOGS ?= 5

HOST ?= localhost
PORT ?= 80
PORT_TIMEOUT ?= 3

DOMAIN ?= example.com
DNS_TYPE ?= A

URL ?= https://example.com
HTTP_TIMEOUT ?= 5

SSL_PORT ?= 443
SSL_WARNING_DAYS ?= 30
SSL_TIMEOUT ?= 5

LOG_FILE ?= $(EXAMPLES_DIR)/sample-log.log
LOG_TOP ?= 5

SOURCE ?= $(EXAMPLES_DIR)/sample-app
DEST ?= ./$(BACKUPS_DIR)

.PHONY: \
	help \
	check-disk check-memory check-cpu \
	check-service check-port check-dns \
	check-http check-ssl \
	analyze-log backup backup-dry-run \
	chmod smoke-test validate-syntax run-examples clean

help:
	@echo "linux-ops-toolkit"
	@echo ""
	@echo "Usage:"
	@echo "  make <target> [VARIABLE=value]"
	@echo ""
	@echo "Host checks:"
	@echo "  make check-disk THRESHOLD=80"
	@echo "  make check-memory MEMORY_THRESHOLD=85"
	@echo "  make check-cpu CPU_MULTIPLIER=1.5"
	@echo ""
	@echo "Service and network checks:"
	@echo "  make check-service SERVICE=nginx SERVICE_LOGS=10"
	@echo "  make check-port HOST=localhost PORT=80 PORT_TIMEOUT=3"
	@echo "  make check-dns DOMAIN=example.com DNS_TYPE=A"
	@echo ""
	@echo "HTTP and TLS checks:"
	@echo "  make check-http URL=https://example.com HTTP_TIMEOUT=5"
	@echo "  make check-ssl DOMAIN=example.com SSL_PORT=443 SSL_WARNING_DAYS=30"
	@echo ""
	@echo "Logs and backup:"
	@echo "  make analyze-log LOG_FILE=examples/sample-log.log LOG_TOP=5"
	@echo "  make backup SOURCE=examples/sample-app DEST=./backups"
	@echo "  make backup-dry-run SOURCE=examples/sample-app DEST=./backups"
	@echo ""
	@echo "Project utilities:"
	@echo "  make chmod"
	@echo "  make validate-syntax"
	@echo "  make smoke-test"
	@echo "  make run-examples"
	@echo "  make clean"

chmod:
	@chmod +x $(SCRIPTS_DIR)/*.sh
	@if [ -f tests/smoke-test.sh ]; then chmod +x tests/smoke-test.sh; fi
	@echo "Executable permissions applied."

check-disk:
	@$(SCRIPTS_DIR)/check-disk.sh --threshold $(THRESHOLD)

check-memory:
	@$(SCRIPTS_DIR)/check-memory.sh --threshold $(MEMORY_THRESHOLD)

check-cpu:
	@$(SCRIPTS_DIR)/check-cpu.sh --multiplier $(CPU_MULTIPLIER)

check-service:
	@$(SCRIPTS_DIR)/check-service.sh $(SERVICE) --logs $(SERVICE_LOGS)

check-port:
	@$(SCRIPTS_DIR)/check-port.sh $(HOST) $(PORT) --timeout $(PORT_TIMEOUT)

check-dns:
	@$(SCRIPTS_DIR)/check-dns.sh $(DOMAIN) --type $(DNS_TYPE)

check-http:
	@$(SCRIPTS_DIR)/check-http-status.sh $(URL) --timeout $(HTTP_TIMEOUT)

check-ssl:
	@$(SCRIPTS_DIR)/check-ssl-expiration.sh $(DOMAIN) --port $(SSL_PORT) --warning-days $(SSL_WARNING_DAYS) --timeout $(SSL_TIMEOUT)

analyze-log:
	@$(SCRIPTS_DIR)/log-analyzer.sh $(LOG_FILE) --top $(LOG_TOP)

backup:
	@$(SCRIPTS_DIR)/backup-folder.sh $(SOURCE) $(DEST)

backup-dry-run:
	@$(SCRIPTS_DIR)/backup-folder.sh $(SOURCE) $(DEST) --dry-run

validate-syntax:
	@echo "Validating Bash syntax..."
	@bash -n $(SCRIPTS_DIR)/*.sh
	@if [ -f tests/smoke-test.sh ]; then bash -n tests/smoke-test.sh; fi
	@echo "Syntax validation completed."

smoke-test: validate-syntax
	@if [ -f tests/smoke-test.sh ]; then \
	  ./tests/smoke-test.sh; \
	else \
	  echo "tests/smoke-test.sh not found. Running basic script help check."; \
	  for script in $(SCRIPTS_DIR)/*.sh; do \
	    echo "Testing $$script --help"; \
	    bash "$$script" --help >/dev/null; \
	  done; \
	  echo "Basic smoke test completed."; \
	fi

run-examples:
	@echo "Running safe examples..."
	@$(SCRIPTS_DIR)/check-disk.sh --threshold $(THRESHOLD) || true
	@$(SCRIPTS_DIR)/check-memory.sh --threshold $(MEMORY_THRESHOLD) || true
	@$(SCRIPTS_DIR)/check-cpu.sh --multiplier $(CPU_MULTIPLIER) || true
	@$(SCRIPTS_DIR)/check-dns.sh $(DOMAIN) --type $(DNS_TYPE) || true
	@$(SCRIPTS_DIR)/check-http-status.sh $(URL) --timeout $(HTTP_TIMEOUT) || true
	@$(SCRIPTS_DIR)/check-ssl-expiration.sh $(DOMAIN) --port $(SSL_PORT) --warning-days $(SSL_WARNING_DAYS) --timeout $(SSL_TIMEOUT) || true
	@$(SCRIPTS_DIR)/log-analyzer.sh $(LOG_FILE) --top $(LOG_TOP) || true
	@$(SCRIPTS_DIR)/backup-folder.sh $(SOURCE) $(DEST) --dry-run || true
	@echo "Safe examples completed. Some checks may return WARNING or CRITICAL depending on the environment."

clean:
	@rm -rf $(BACKUPS_DIR)
	@echo "Generated backup directory removed."
