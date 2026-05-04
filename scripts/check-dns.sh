#!/usr/bin/env bash
# ==============================================================================
# Name: check-dns.sh
# Description: Resolves DNS records for a domain and reports whether resolution is
#              working.
#
# Dependencies: dig or host or nslookup
# Usage: ./check-dns.sh DOMAIN [--type RECORD_TYPE]
# Example: ./check-dns.sh example.com --type A
#
# Exit codes:
#   0 = OK DNS resolution succeeded
#   1 = WARNING DNS resolution failed
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input or no DNS tool available
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_RECORD_TYPE="A"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} DOMAIN [--type RECORD_TYPE]

Options:
  -t, --type RECORD_TYPE  DNS record type. Default: ${DEFAULT_RECORD_TYPE}
  -h, --help              Show this help message.

Examples:
  ${SCRIPT_NAME} example.com
  ${SCRIPT_NAME} example.com --type MX
  ${SCRIPT_NAME} example.com --type TXT
EOF
}

log() {
  local level="$1"
  local message="$2"
  printf '[%s] %s\n' "$level" "$message"
}

parse_args() {
  DOMAIN=""
  RECORD_TYPE="$DEFAULT_RECORD_TYPE"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -t|--type)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        RECORD_TYPE="${2^^}"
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
}

resolve_with_dig() {
  dig +short "$DOMAIN" "$RECORD_TYPE"
}

resolve_with_host() {
  host -t "$RECORD_TYPE" "$DOMAIN"
}

resolve_with_nslookup() {
  nslookup -type="$RECORD_TYPE" "$DOMAIN"
}

main() {
  parse_args "$@"

  local resolver output status_code

  printf 'DNS resolution report\n\n'
  printf 'Domain:      %s\n' "$DOMAIN"
  printf 'Record type: %s\n\n' "$RECORD_TYPE"

  if command -v dig >/dev/null 2>&1; then
    resolver="dig"
    output="$(resolve_with_dig 2>/dev/null || true)"
  elif command -v host >/dev/null 2>&1; then
    resolver="host"
    output="$(resolve_with_host 2>/dev/null || true)"
  elif command -v nslookup >/dev/null 2>&1; then
    resolver="nslookup"
    output="$(resolve_with_nslookup 2>/dev/null || true)"
  else
    log "UNKNOWN" "No DNS tool found. Install dig, host, or nslookup."
    exit 3
  fi

  printf 'Resolver: %s\n\n' "$resolver"

  if [[ -n "$output" ]]; then
    printf '%s\n\n' "$output"
    log "OK" "DNS resolution succeeded"
    status_code="0"
  else
    log "WARNING" "DNS resolution returned no records"
    status_code="1"
  fi

  exit "$status_code"
}

main "$@"
