#!/usr/bin/env bash
# ==============================================================================
# Name: check-disk.sh
# Description: Checks disk usage for mounted filesystems and reports entries above
#              a configurable usage threshold.
#
# Dependencies: df, awk, sort
# Usage: ./check-disk.sh [--threshold PERCENT]
# Example: ./check-disk.sh --threshold 80
#
# Exit codes:
#   0 = OK       No filesystem is above the threshold
#   1 = WARNING  At least one filesystem is above the threshold
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN  Invalid input or missing dependency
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
  ${SCRIPT_NAME} --threshold 90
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
  require_command "df"
  require_command "awk"
  require_command "sort"
  parse_args "$@"

  local warnings="0"

  printf 'Disk usage report\n'
  printf 'Threshold: %s%%\n\n' "$THRESHOLD"
  printf '%-30s %-8s %-10s %-10s %-10s %s\n' "Filesystem" "Use%" "Size" "Used" "Avail" "Mount"

  # -P keeps df output portable and one-line-per-filesystem.
  while read -r filesystem size used avail percent mountpoint; do
    local usage_percent="${percent%%%}"
    printf '%-30s %-8s %-10s %-10s %-10s %s\n' \
      "$filesystem" "$percent" "$size" "$used" "$avail" "$mountpoint"

    if (( usage_percent >= THRESHOLD )); then
      warnings="1"
    fi
  done < <(df -hP | awk 'NR > 1 {print $1, $2, $3, $4, $5, $6}' | sort -k6)

  printf '\n'
  if [[ "$warnings" == "1" ]]; then
    log "WARNING" "One or more filesystems are above ${THRESHOLD}%"
    exit 1
  fi

  log "OK" "All filesystems are below ${THRESHOLD}%"
}

main "$@"
