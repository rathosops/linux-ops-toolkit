#!/usr/bin/env bash
# ==============================================================================
# Name: backup-folder.sh
# Description: Creates a compressed tar.gz backup from a source folder.
#
# Dependencies: tar, date, mkdir, basename
# Usage: ./backup-folder.sh SOURCE_DIR DEST_DIR [--dry-run]
# Example: ./backup-folder.sh /var/log ./backups
#
# Exit codes:
#   0 = OK Backup created successfully or dry run succeeded
#   1 = WARNING Reserved for future use
#   2 = CRITICAL Backup failed
#   3 = UNKNOWN Invalid input or missing dependency
# ==============================================================================

set -Eeuo pipefail
IFS=$'\n\t'

readonly SCRIPT_NAME="$(basename "$0")"

usage() {
  cat <<EOF
Usage:
  ${SCRIPT_NAME} SOURCE_DIR DEST_DIR [--dry-run]

Options:
  --dry-run   Show what would be backed up without creating the archive.
  -h, --help  Show this help message.

Examples:
  ${SCRIPT_NAME} /var/log ./backups
  ${SCRIPT_NAME} ./app ./backups --dry-run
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
  SOURCE_DIR=""
  DEST_DIR=""
  DRY_RUN="false"

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run)
        DRY_RUN="true"
        shift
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
        if [[ -z "$SOURCE_DIR" ]]; then
          SOURCE_DIR="$1"
        elif [[ -z "$DEST_DIR" ]]; then
          DEST_DIR="$1"
        else
          log "UNKNOWN" "Too many positional arguments"
          usage
          exit 3
        fi
        shift
        ;;
    esac
  done

  if [[ -z "$SOURCE_DIR" || -z "$DEST_DIR" ]]; then
    log "UNKNOWN" "SOURCE_DIR and DEST_DIR are required"
    usage
    exit 3
  fi

  if [[ ! -d "$SOURCE_DIR" ]]; then
    log "UNKNOWN" "Source directory not found: ${SOURCE_DIR}"
    exit 3
  fi

  if [[ ! -r "$SOURCE_DIR" ]]; then
    log "UNKNOWN" "Source directory is not readable: ${SOURCE_DIR}"
    exit 3
  fi
}

main() {
  require_command "tar"
  require_command "date"
  require_command "mkdir"
  require_command "basename"
  parse_args "$@"

  local timestamp source_name archive_name archive_path source_parent source_basename
  timestamp="$(date +%Y%m%d-%H%M%S)"
  source_name="$(basename "$SOURCE_DIR")"
  source_name="${source_name// /-}"
  archive_name="${source_name}-${timestamp}.tar.gz"
  archive_path="${DEST_DIR%/}/${archive_name}"
  source_parent="$(cd "$(dirname "$SOURCE_DIR")" && pwd)"
  source_basename="$(basename "$SOURCE_DIR")"

  printf 'Backup report\n\n'
  printf 'Source:      %s\n' "$SOURCE_DIR"
  printf 'Destination: %s\n' "$DEST_DIR"
  printf 'Archive:     %s\n' "$archive_path"
  printf 'Dry run:     %s\n\n' "$DRY_RUN"

  if [[ "$DRY_RUN" == "true" ]]; then
    log "OK" "Dry run completed. No backup was created."
    exit 0
  fi

  mkdir -p "$DEST_DIR"

  if tar -czf "$archive_path" -C "$source_parent" "$source_basename"; then
    log "OK" "Backup created successfully: ${archive_path}"
    exit 0
  fi

  log "CRITICAL" "Backup failed"
  exit 2
}

main "$@"
