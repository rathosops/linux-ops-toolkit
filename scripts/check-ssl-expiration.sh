#!/usr/bin/env bash
# ==============================================================================
# Name: check-ssl-expiration.sh
# Description: Checks how many days remain before a TLS/SSL certificate expires.
#
# Dependencies: openssl, date, awk, timeout
# Usage: ./check-ssl-expiration.sh DOMAIN [--port PORT] [--warning-days DAYS]
# Example: ./check-ssl-expiration.sh example.com --warning-days 30
#
# Exit codes:
#   0 = OK Certificate expires after warning threshold
#   1 = WARNING Certificate expires within warning threshold
#   2 = CRITICAL Certificate is expired
#   3 = UNKNOWN Invalid input, missing dependency, or connection failure
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_PORT="443"
readonly DEFAULT_WARNING_DAYS="30"
readonly DEFAULT_TIMEOUT="10"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} DOMAIN [--port PORT] [--warning-days DAYS] [--timeout SECONDS]

Options:
  -p, --port PORT           TLS port. Default: ${DEFAULT_PORT}
  -w, --warning-days DAYS   Warning threshold in days. Default: ${DEFAULT_WARNING_DAYS}
  -T, --timeout SECONDS     Connection timeout. Default: ${DEFAULT_TIMEOUT}
  -h, --help                Show this help message.

Examples:
  ${SCRIPT_NAME} example.com
  ${SCRIPT_NAME} example.com --warning-days 15
  ${SCRIPT_NAME} internal.example.com --port 8443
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
  DOMAIN=""
  PORT="$DEFAULT_PORT"
  WARNING_DAYS="$DEFAULT_WARNING_DAYS"
  TIMEOUT_SECONDS="$DEFAULT_TIMEOUT"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -p|--port)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        PORT="$2"
        shift 2
        ;;
      -w|--warning-days)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        WARNING_DAYS="$2"
        shift 2
        ;;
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
        if [[ -n "$DOMAIN" ]]; then
          log "UNKNOWN" "Only one domain is supported"
          usage
          exit 3
        fi
        DOMAIN="$1"
        shift
        ;;
    esac
  done

  if [[ -z "$DOMAIN" ]]; then
    log "UNKNOWN" "Domain is required"
    usage
    exit 3
  fi

  if ! is_integer "$PORT" || (( PORT < 1 || PORT > 65535 )); then
    log "UNKNOWN" "PORT must be an integer between 1 and 65535. Received: ${PORT}"
    exit 3
  fi

  if ! is_integer "$WARNING_DAYS"; then
    log "UNKNOWN" "Warning days must be an integer. Received: ${WARNING_DAYS}"
    exit 3
  fi

  if ! is_integer "$TIMEOUT_SECONDS" || (( TIMEOUT_SECONDS < 1 )); then
    log "UNKNOWN" "Timeout must be a positive integer. Received: ${TIMEOUT_SECONDS}"
    exit 3
  fi
}

main() {
  require_command "openssl"
  require_command "date"
  require_command "timeout"
  parse_args "$@"

  local cert_info end_date end_epoch now_epoch days_remaining status_code

  cert_info="$(timeout "$TIMEOUT_SECONDS" openssl s_client \
    -servername "$DOMAIN" \
    -connect "${DOMAIN}:${PORT}" \
    </dev/null 2>/dev/null | openssl x509 -noout -enddate 2>/dev/null || true)"

  if [[ -z "$cert_info" || ! "$cert_info" =~ ^notAfter= ]]; then
    log "UNKNOWN" "Could not retrieve certificate expiration date for ${DOMAIN}:${PORT}"
    exit 3
  fi

  end_date="${cert_info#notAfter=}"
  end_epoch="$(date -d "$end_date" +%s 2>/dev/null || true)"
  now_epoch="$(date +%s)"

  if [[ -z "$end_epoch" ]]; then
    log "UNKNOWN" "Could not parse certificate expiration date: ${end_date}"
    exit 3
  fi

  days_remaining=$(( (end_epoch - now_epoch) / 86400 ))

  printf 'SSL certificate report\n\n'
  printf 'Domain:          %s\n' "$DOMAIN"
  printf 'Port:            %s\n' "$PORT"
  printf 'Expiration date: %s\n' "$end_date"
  printf 'Days remaining:  %s\n' "$days_remaining"
  printf 'Warning days:    %s\n\n' "$WARNING_DAYS"

  if (( days_remaining < 0 )); then
    log "CRITICAL" "Certificate is expired"
    status_code="2"
  elif (( days_remaining <= WARNING_DAYS )); then
    log "WARNING" "Certificate expires within ${WARNING_DAYS} days"
    status_code="1"
  else
    log "OK" "Certificate is valid beyond warning threshold"
    status_code="0"
  fi

  exit "$status_code"
}

main "$@"
