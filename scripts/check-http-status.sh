#!/usr/bin/env bash
# ==============================================================================
# Name: check-http-status.sh
# Description: Checks HTTP status code and response time for a URL.
#
# Dependencies: curl, awk
# Usage: ./check-http-status.sh URL [--timeout SECONDS]
# Example: ./check-http-status.sh https://example.com --timeout 5
#
# Exit codes:
#   0 = OK HTTP status is 2xx or 3xx
#   1 = WARNING HTTP status is 4xx, 5xx, or request failed
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_TIMEOUT="5"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} URL [--timeout SECONDS]

Options:
  -T, --timeout SECONDS  Request timeout. Default: ${DEFAULT_TIMEOUT}
  -h, --help             Show this help message.

Examples:
  ${SCRIPT_NAME} https://example.com
  ${SCRIPT_NAME} https://example.com --timeout 10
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
  URL=""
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
        if [[ -n "$URL" ]]; then
          log "UNKNOWN" "Only one URL is supported"
          usage
          exit 3
        fi
        URL="$1"
        shift
        ;;
    esac
  done

  if [[ -z "$URL" ]]; then
    log "UNKNOWN" "URL is required"
    usage
    exit 3
  fi

  if [[ ! "$URL" =~ ^https?:// ]]; then
    log "UNKNOWN" "URL must start with http:// or https://"
    exit 3
  fi

  if ! is_integer "$TIMEOUT_SECONDS" || (( TIMEOUT_SECONDS < 1 )); then
    log "UNKNOWN" "Timeout must be a positive integer. Received: ${TIMEOUT_SECONDS}"
    exit 3
  fi
}

main() {
  require_command "curl"
  require_command "awk"
  parse_args "$@"

  local curl_output http_code response_time status_code

  printf 'HTTP status report\n\n'
  printf 'URL:     %s\n' "$URL"
  printf 'Timeout: %ss\n\n' "$TIMEOUT_SECONDS"

  curl_output="$(curl \
    --silent \
    --show-error \
    --location \
    --max-time "$TIMEOUT_SECONDS" \
    --output /dev/null \
    --write-out '%{http_code} %{time_total}' \
    "$URL" 2>&1 || true)"

  if [[ ! "$curl_output" =~ ^[0-9]{3}[[:space:]] ]]; then
    printf 'Curl output: %s\n\n' "$curl_output"
    log "WARNING" "HTTP request failed"
    exit 1
  fi

  http_code="$(awk '{print $1}' <<< "$curl_output")"
  response_time="$(awk '{print $2}' <<< "$curl_output")"

  printf 'HTTP status:   %s\n' "$http_code"
  printf 'Response time: %ss\n\n' "$response_time"

  if (( http_code >= 200 && http_code < 400 )); then
    log "OK" "HTTP endpoint is healthy"
    status_code="0"
  else
    log "WARNING" "HTTP endpoint returned a non-success status"
    status_code="1"
  fi

  exit "$status_code"
}

main "$@"
