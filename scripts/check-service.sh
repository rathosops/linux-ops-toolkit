#!/usr/bin/env bash
# ==============================================================================
# Name: check-service.sh
# Description: Checks whether a systemd service is active and optionally prints
#              recent journal logs.
#
# Dependencies: systemctl, journalctl
# Usage: ./check-service.sh SERVICE [--logs LINES]
# Example: ./check-service.sh nginx --logs 5
#
# Exit codes:
#   0 = OK Service is active
#   1 = WARNING Service is inactive, failed, or not enabled
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input, missing dependency, or systemd unavailable
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_LOG_LINES="5"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} SERVICE [--logs LINES]

Options:
  -l, --logs LINES  Number of recent journal lines to show. Default: ${DEFAULT_LOG_LINES}
  -h, --help        Show this help message.

Examples:
  ${SCRIPT_NAME} nginx
  ${SCRIPT_NAME} docker --logs 10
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
  SERVICE_NAME=""
  LOG_LINES="$DEFAULT_LOG_LINES"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -l|--logs)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        LOG_LINES="$2"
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
        if [[ -n "$SERVICE_NAME" ]]; then
          log "UNKNOWN" "Only one service name is supported"
          usage
          exit 3
        fi
        SERVICE_NAME="$1"
        shift
        ;;
    esac
  done

  if [[ -z "$SERVICE_NAME" ]]; then
    log "UNKNOWN" "Service name is required"
    usage
    exit 3
  fi

  if ! is_integer "$LOG_LINES"; then
    log "UNKNOWN" "Log lines must be an integer. Received: ${LOG_LINES}"
    exit 3
  fi
}

main() {
  require_command "systemctl"
  require_command "journalctl"
  parse_args "$@"

  if ! systemctl list-unit-files >/dev/null 2>&1; then
    log "UNKNOWN" "systemd does not appear to be available in this environment"
    exit 3
  fi

  local active_state enabled_state status_code
  active_state="$(systemctl is-active "$SERVICE_NAME" 2>/dev/null || true)"
  enabled_state="$(systemctl is-enabled "$SERVICE_NAME" 2>/dev/null || true)"

  printf 'Service report\n\n'
  printf 'Service:       %s\n' "$SERVICE_NAME"
  printf 'Active state:  %s\n' "${active_state:-unknown}"
  printf 'Enabled state: %s\n\n' "${enabled_state:-unknown}"

  printf 'Recent logs:\n'
  journalctl -u "$SERVICE_NAME" -n "$LOG_LINES" --no-pager 2>/dev/null || printf 'No journal logs available for this service.\n'
  printf '\n'

  if [[ "$active_state" == "active" ]]; then
    log "OK" "Service is active"
    status_code="0"
  else
    log "WARNING" "Service is not active"
    status_code="1"
  fi

  exit "$status_code"
}

main "$@"
