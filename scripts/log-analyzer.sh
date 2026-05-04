#!/usr/bin/env bash
# ==============================================================================
# Name: log-analyzer.sh
# Description: Performs a simple log analysis, counting common severity keywords
#              and showing the most repeated log lines.
#
# Dependencies: grep, sort, uniq, head, sed
# Usage: ./log-analyzer.sh LOG_FILE [--top N]
# Example: ./log-analyzer.sh /var/log/nginx/error.log --top 10
#
# Exit codes:
#   0 = OK No critical/error patterns found
#   1 = WARNING Error-like patterns found
#   2 = CRITICAL Critical patterns found
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_TOP="5"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} LOG_FILE [--top N]

Options:
  -n, --top N  Number of repeated lines to show. Default: ${DEFAULT_TOP}
  -h, --help   Show this help message.

Examples:
  ${SCRIPT_NAME} examples/sample-log.log
  ${SCRIPT_NAME} /var/log/syslog --top 10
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

count_pattern() {
  local pattern="$1"
  grep -Eic "$pattern" "$LOG_FILE" || true
}

parse_args() {
  LOG_FILE=""
  TOP_LINES="$DEFAULT_TOP"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -n|--top)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        TOP_LINES="$2"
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
        if [[ -n "$LOG_FILE" ]]; then
          log "UNKNOWN" "Only one log file is supported"
          usage
          exit 3
        fi
        LOG_FILE="$1"
        shift
        ;;
    esac
  done

  if [[ -z "$LOG_FILE" ]]; then
    log "UNKNOWN" "Log file is required"
    usage
    exit 3
  fi

  if [[ ! -f "$LOG_FILE" ]]; then
    log "UNKNOWN" "Log file not found: ${LOG_FILE}"
    exit 3
  fi

  if [[ ! -r "$LOG_FILE" ]]; then
    log "UNKNOWN" "Log file is not readable: ${LOG_FILE}"
    exit 3
  fi

  if ! is_integer "$TOP_LINES" || (( TOP_LINES < 1 )); then
    log "UNKNOWN" "Top value must be a positive integer. Received: ${TOP_LINES}"
    exit 3
  fi
}

main() {
  require_command "grep"
  require_command "sort"
  require_command "uniq"
  require_command "head"
  require_command "sed"
  parse_args "$@"

  local critical_count error_count warning_count status_code
  critical_count="$(count_pattern 'critical|fatal|panic')"
  error_count="$(count_pattern 'error|failed|failure|exception')"
  warning_count="$(count_pattern 'warning|warn')"

  printf 'Log analysis report\n\n'
  printf 'File: %s\n\n' "$LOG_FILE"
  printf 'Critical/Fatal/Panic: %s\n' "$critical_count"
  printf 'Error/Failed:         %s\n' "$error_count"
  printf 'Warning/Warn:         %s\n\n' "$warning_count"

  printf 'Top repeated lines:\n'
  # sed trims leading spaces after uniq -c to keep output readable.
  sort "$LOG_FILE" | uniq -c | sort -rn | head -n "$TOP_LINES" | sed 's/^ *//'
  printf '\n'

  if (( critical_count > 0 )); then
    log "CRITICAL" "Critical log patterns found"
    status_code="2"
  elif (( error_count > 0 || warning_count > 0 )); then
    log "WARNING" "Warning or error log patterns found"
    status_code="1"
  else
    log "OK" "No warning, error, or critical patterns found"
    status_code="0"
  fi

  exit "$status_code"
}

main "$@"
