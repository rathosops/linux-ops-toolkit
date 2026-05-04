#!/usr/bin/env bash
# ==============================================================================
# Name: check-cpu.sh
# Description: Checks CPU load average compared to available CPU cores.
#
# Dependencies: awk, nproc, uptime
# Usage: ./check-cpu.sh [--multiplier NUMBER]
# Example: ./check-cpu.sh --multiplier 1.5
#
# Exit codes:
#   0 = OK
#   1 = WARNING Load average is higher than cores * multiplier
#   2 = CRITICAL Reserved for future use
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"
readonly DEFAULT_MULTIPLIER="1.0"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} [--multiplier NUMBER]

Options:
  -m, --multiplier NUMBER  Warning limit multiplier. Default: ${DEFAULT_MULTIPLIER}
                            Example: cores=4 and multiplier=1.5 => warning above 6.0
  -h, --help               Show this help message.

Examples:
  ${SCRIPT_NAME}
  ${SCRIPT_NAME} --multiplier 1.5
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

parse_args() {
  MULTIPLIER="$DEFAULT_MULTIPLIER"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -m|--multiplier)
        if [[ $# -lt 2 ]]; then
          log "UNKNOWN" "Missing value for $1"
          usage
          exit 3
        fi
        MULTIPLIER="$2"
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

  if ! awk -v value="$MULTIPLIER" 'BEGIN { exit !(value > 0) }'; then
    log "UNKNOWN" "Multiplier must be a positive number. Received: ${MULTIPLIER}"
    exit 3
  fi
}

main() {
  require_command "awk"
  require_command "nproc"
  require_command "uptime"
  parse_args "$@"

  local cores load_1 load_5 load_15 limit status_code
  cores="$(nproc)"
  read -r load_1 load_5 load_15 < <(awk '{print $(NF-2), $(NF-1), $NF}' /proc/loadavg)
  limit="$(awk -v cores="$cores" -v multiplier="$MULTIPLIER" 'BEGIN { printf "%.2f", cores * multiplier }')"

  printf 'CPU load report\n\n'
  printf 'CPU cores:       %s\n' "$cores"
  printf 'Load average:    %s %s %s\n' "$load_1" "$load_5" "$load_15"
  printf 'Warning limit:   %s\n\n' "$limit"

  if awk -v load="$load_1" -v limit="$limit" 'BEGIN { exit !(load >= limit) }'; then
    log "WARNING" "1-minute load average is above the configured limit"
    status_code="1"
  else
    log "OK" "1-minute load average is within the configured limit"
    status_code="0"
  fi

  exit "$status_code"
}

main "$@"
