#!/usr/bin/env bash
# ==============================================================================
# Name: check-memory.sh
# Description: Shows memory usage and returns WARNING when used memory is above a
#              configurable threshold.
#
# Dependencies: free, awk
# Usage: ./check-memory.sh [--threshold PERCENT]
# Example: ./check-memory.sh --threshold 85
#
# Exit codes:
#   0 = OK
#   1 = WARNING
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_THRESHOLD="80"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} [--threshold PERCENT]

Options:
  -t, --threshold PERCENT  Warning threshold from 1 to 100. Default: ${DEFAULT_THRESHOLD}
  -h, --help               Show this help message.

Examples:
  ${SCRIPT_NAME}
  ${SCRIPT_NAME} --threshold 85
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
  THRESHOLD="$DEFAULT_THRESHOLD"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -t|--threshold)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        THRESHOLD="$2"
        shift 2
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        log "UNKNOWN" "Unknown argument: $1"
        usage
        exit 3
        ;;
    esac
  done

  if ! is_integer "$THRESHOLD" || (( THRESHOLD < 1 || THRESHOLD > 100 )); then
    log "UNKNOWN" "Threshold must be an integer between 1 and 100. Received: ${THRESHOLD}"
    exit 3
  fi
}

main() {
  require_command "free"
  require_command "awk"
  parse_args "$@"

  local total used free_mem shared buff_cache available used_percent

  read -r total used free_mem shared buff_cache available < <(free -m | awk '/^Mem:/ {print $2, $3, $4, $5, $6, $7}')
  used_percent=$(( used * 100 / total ))

  printf 'Memory usage report\n'
  printf 'Threshold: %s%%\n\n' "$THRESHOLD"
  printf 'Total:        %s MB\n' "$total"
  printf 'Used:         %s MB\n' "$used"
  printf 'Free:         %s MB\n' "$free_mem"
  printf 'Shared:       %s MB\n' "$shared"
  printf 'Buff/Cache:   %s MB\n' "$buff_cache"
  printf 'Available:    %s MB\n' "$available"
  printf 'Used percent: %s%%\n\n' "$used_percent"

  if (( used_percent >= THRESHOLD )); then
    log "WARNING" "Memory usage is above ${THRESHOLD}%"
    exit 1
  fi

  log "OK" "Memory usage is below ${THRESHOLD}%"
}

main "$@"
