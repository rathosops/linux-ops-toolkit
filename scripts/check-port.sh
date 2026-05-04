#!/usr/bin/env bash
# ==============================================================================
# Name: check-port.sh
# Description: Checks whether a TCP port is reachable on a host.
#
# Dependencies: timeout; Bash /dev/tcp support. nc is used when available.
# Usage: ./check-port.sh HOST PORT [--timeout SECONDS]
# Example: ./check-port.sh localhost 5432 --timeout 3
#
# Exit codes:
#   0 = OK Port is open/reachable
#   1 = WARNING Port is closed/unreachable
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_TIMEOUT="3"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} HOST PORT [--timeout SECONDS]

Options:
  -T, --timeout SECONDS  Connection timeout. Default: ${DEFAULT_TIMEOUT}
  -h, --help             Show this help message.

Examples:
  ${SCRIPT_NAME} localhost 80
  ${SCRIPT_NAME} database.internal 5432 --timeout 5
EOF
}

log() {
  local level="$1"
  local message="$2"
  printf '[%s] %s\n' "$level" "$message"
}

require_command() {
  local command_name="$1"
  if ! command -v "$command_name" >/dev/null 2>&1; then
    log "UNKNOWN" "Required command not found: ${command_name}"
    exit 3
  fi
}

is_integer() {
  local value="$1"
  [[ "$value" =~ ^[0-9]+$ ]]
}

parse_args() {
  HOST=""
  PORT=""
  TIMEOUT_SECONDS="$DEFAULT_TIMEOUT"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -T|--timeout)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        TIMEOUT_SECONDS="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      -* )
        log "UNKNOWN" "Unknown argument: $1"
        usage
        exit 3
        ;;
      *)
        if [[ -z "$HOST" ]]; then
          HOST="$1"
        elif [[ -z "$PORT" ]]; then
          PORT="$1"
        else
          log "UNKNOWN" "Too many positional arguments"
          usage
          exit 3
        fi
        shift
        ;;
    esac
  done

  if [[ -z "$HOST" || -z "$PORT" ]]; then
    log "UNKNOWN" "HOST and PORT are required"
    usage
    exit 3
  fi

  if ! is_integer "$PORT" || (( PORT < 1 || PORT > 65535 )); then
    log "UNKNOWN" "PORT must be an integer between 1 and 65535. Received: ${PORT}"
    exit 3
  fi

  if ! is_integer "$TIMEOUT_SECONDS" || (( TIMEOUT_SECONDS < 1 )); then
    log "UNKNOWN" "Timeout must be a positive integer. Received: ${TIMEOUT_SECONDS}"
    exit 3
  fi
}

check_with_nc() {
  nc -z -w "$TIMEOUT_SECONDS" "$HOST" "$PORT" >/dev/null 2>&1
}

check_with_dev_tcp() {
  timeout "$TIMEOUT_SECONDS" bash -c "</dev/tcp/${HOST}/${PORT}" >/dev/null 2>&1
}

main() {
  require_command "timeout"
  parse_args "$@"

  local status_code

  printf 'TCP port report\n\n'
  printf 'Host:    %s\n' "$HOST"
  printf 'Port:    %s\n' "$PORT"
  printf 'Timeout: %ss\n\n' "$TIMEOUT_SECONDS"

  if command -v nc >/dev/null 2>&1; then
    if check_with_nc; then
      log "OK" "Port is open"
      status_code="0"
    else
      log "WARNING" "Port is closed or unreachable"
      status_code="1"
    fi
  else
    if check_with_dev_tcp; then
      log "OK" "Port is open"
      status_code="0"
    else
      log "WARNING" "Port is closed or unreachable"
      status_code="1"
    fi
  fi

  exit "$status_code"
}

main "$@"
