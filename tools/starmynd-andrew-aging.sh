#!/usr/bin/env bash
# starmynd-andrew-aging.sh
# SM-054 Wave 1B deliverable.
# Cron-driven aging sweep: moves stale inbox items to inbox/aged/<YYYY-MM>/.
# Appends a structured block to inbox/aged/aging-log.md after every run.
# Safe to run on cron: no interactive prompts, exit 0 on empty inbox.
# Override ANDREW_ROOT env var for smoke tests.

set -euo pipefail

# ---------------------------------------------------------------------------
# Top-level path constants (override ANDREW_ROOT for testing)
# ---------------------------------------------------------------------------
ANDREW_ROOT="${ANDREW_ROOT:-/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew}"
INBOX_ROOT="${ANDREW_ROOT}/inbox"
AGED_ROOT="${INBOX_ROOT}/aged"
LOG_PATH="${AGED_ROOT}/aging-log.md"

# ---------------------------------------------------------------------------
# Source folders and their thresholds (hours)
# Associative array: source-name -> threshold-hours
# ---------------------------------------------------------------------------
declare -A SOURCE_THRESHOLDS=(
  [gmail]=72
  [manual]=72
  [brain-dump]=72
  [swarm-surface]=72
  [scheduled]=336
)

# ---------------------------------------------------------------------------
# Runtime state (mutated by main loop and sub-functions)
# ---------------------------------------------------------------------------
DRY_RUN=false
VERBOSE=false
RUN_START_EPOCH=""
RUN_START_ISO=""

declare -a AGED_FILES_ORIG=()
declare -a AGED_FILES_DEST=()
declare -a AGED_FILES_SRC=()
declare -a AGED_FILES_HOURS=()
SCANNED_COUNT=0
FOLDERS_WITH_FILES=0

# ---------------------------------------------------------------------------
parse_args() {
  local arg
  for arg in "$@"; do
    case "$arg" in
      --dry-run)  DRY_RUN=true ;;
      --verbose)  VERBOSE=true ;;
      --help)
        cat <<'HELP'
Usage: starmynd-andrew-aging.sh [--dry-run] [--verbose] [--help]

Scans starmynd-andrew inbox folders for stale markdown files and moves
them to inbox/aged/<YYYY-MM>/. Appends a structured block to
inbox/aged/aging-log.md after every run.

Options:
  (none)       Real sweep. Files are moved.
  --dry-run    List stale candidates; move nothing.
  --verbose    Print per-file decisions to stderr.
  --help       Show this message and exit.

Environment:
  ANDREW_ROOT  Override workspace root for testing.
               Default: /mnt/c/.../starmynd-andrew

Thresholds:
  gmail, manual, brain-dump, swarm-surface  72 hours
  scheduled                                 336 hours (14 days)

Exit codes:
  0  Normal completion (including 0-items-aged, concurrent-lock-held).
  1  Fatal error.
HELP
        exit 0
        ;;
      *)
        echo "Unknown argument: ${arg}" >&2
        exit 1
        ;;
    esac
  done
}

# ---------------------------------------------------------------------------
threshold_for_source() {
  # Args: $1 = source folder basename
  # Outputs the threshold in hours, defaulting to 72.
  local src="$1"
  if [[ -v "SOURCE_THRESHOLDS[${src}]" ]]; then
    printf '%s\n' "${SOURCE_THRESHOLDS[${src}]}"
  else
    printf '%s\n' "72"
  fi
}

# ---------------------------------------------------------------------------
read_frontmatter_field() {
  # Args: $1 = file path, $2 = field name
  # Outputs the value of the field from the first YAML frontmatter block,
  # or empty string if not found.
  local filepath="$1"
  local field="$2"
  local found_start=false
  local in_fm=false
  local line

  while IFS= read -r line; do
    if [[ "$line" == "---" ]] && ! "$found_start"; then
      found_start=true
      in_fm=true
      continue
    fi
    if "$in_fm" && { [[ "$line" == "---" ]] || [[ "$line" == "..." ]]; }; then
      break
    fi
    if "$in_fm" && [[ "$line" =~ ^[[:space:]]*${field}:[[:space:]]*(.*) ]]; then
      local val="${BASH_REMATCH[1]}"
      # Strip surrounding single or double quotes
      val="${val#\"}" ; val="${val%\"}"
      val="${val#\'}" ; val="${val%\'}"
      # Strip trailing whitespace
      val="${val%"${val##*[![:space:]]}"}"
      printf '%s\n' "$val"
      return 0
    fi
  done < "$filepath"
  printf '%s\n' ""
}

# ---------------------------------------------------------------------------
iso_to_epoch() {
  # Args: $1 = ISO 8601 string (e.g. 2026-04-20T00:00:00Z or 2026-04-20)
  # Outputs unix epoch seconds, or empty on failure.
  local ts="$1"
  local normalised="${ts//T/ }"
  normalised="${normalised%Z}"
  date -d "$normalised" +%s 2>/dev/null || printf '%s\n' ""
}

# ---------------------------------------------------------------------------
file_age_hours() {
  # Args: $1 = file path
  # Outputs age in whole hours (integer), or empty string on failure.
  local filepath="$1"
  local ref_epoch=""
  local captured_at received_at

  # Priority 1: captured_at frontmatter field
  captured_at=$(read_frontmatter_field "$filepath" "captured_at")
  if [[ -n "$captured_at" ]]; then
    ref_epoch=$(iso_to_epoch "$captured_at")
  fi

  # Priority 2: received_at frontmatter field
  if [[ -z "$ref_epoch" ]]; then
    received_at=$(read_frontmatter_field "$filepath" "received_at")
    if [[ -n "$received_at" ]]; then
      ref_epoch=$(iso_to_epoch "$received_at")
    fi
  fi

  # Priority 3: mtime
  if [[ -z "$ref_epoch" ]]; then
    ref_epoch=$(stat -c %Y "$filepath" 2>/dev/null || printf '%s\n' "")
  fi

  if [[ -z "$ref_epoch" ]]; then
    printf '%s\n' ""
    return
  fi

  local now_epoch diff_secs age_hours
  now_epoch=$(date +%s)
  diff_secs=$(( now_epoch - ref_epoch ))
  age_hours=$(( diff_secs / 3600 ))
  printf '%d\n' "$age_hours"
}

# ---------------------------------------------------------------------------
update_status_frontmatter() {
  # Args: $1 = file path
  # Sets status: aged in the YAML frontmatter.
  # If frontmatter exists, replaces an existing status line or inserts one.
  # If no frontmatter exists, prepends a minimal block.
  local filepath="$1"
  local tmpfile
  tmpfile=$(mktemp)

  local first_line
  first_line=$(head -n 1 "$filepath")

  if [[ "$first_line" == "---" ]]; then
    # State machine: open_seen=false initially
    local open_seen=false
    local status_written=false
    local in_fm=true
    local line

    while IFS= read -r line; do
      if "$in_fm"; then
        if ! "$open_seen"; then
          # First line was already "---"; we are inside the frontmatter body now.
          # The opening "---" was consumed by head above; we see body lines here.
          # Actually we re-read the file from the start, so the first line IS "---".
          # Mark it opened and continue writing it.
          open_seen=true
          printf '%s\n' "$line" >> "$tmpfile"
          continue
        fi
        # Inside frontmatter body lines
        if [[ "$line" == "---" ]] || [[ "$line" == "..." ]]; then
          # Closing delimiter reached. Insert status if not yet written.
          if ! "$status_written"; then
            printf '%s\n' "status: aged" >> "$tmpfile"
            status_written=true
          fi
          printf '%s\n' "$line" >> "$tmpfile"
          in_fm=false
          continue
        fi
        if [[ "$line" =~ ^[[:space:]]*status:[[:space:]] ]]; then
          printf '%s\n' "status: aged" >> "$tmpfile"
          status_written=true
        else
          printf '%s\n' "$line" >> "$tmpfile"
        fi
      else
        printf '%s\n' "$line" >> "$tmpfile"
      fi
    done < "$filepath"

    # Edge case: file ends without a closing ---
    if "$in_fm" && ! "$status_written"; then
      printf '%s\n' "status: aged" >> "$tmpfile"
    fi
  else
    # No frontmatter: prepend a minimal block.
    printf '%s\n' "---" "status: aged" "---" > "$tmpfile"
    cat "$filepath" >> "$tmpfile"
  fi

  mv "$tmpfile" "$filepath"
}

# ---------------------------------------------------------------------------
age_one_file() {
  # Args: $1 = absolute path, $2 = source folder basename, $3 = threshold hours
  local filepath="$1"
  local src_name="$2"
  local threshold_hours="$3"
  local filename
  filename=$(basename "$filepath")

  # Skip symlinks
  if [[ -L "$filepath" ]]; then
    if "$VERBOSE"; then printf 'SKIP (symlink): %s\n' "$filepath" >&2; fi
    return
  fi

  local age_hours
  age_hours=$(file_age_hours "$filepath")

  if [[ -z "$age_hours" ]]; then
    printf 'SKIP (unreadable timestamp): %s\n' "$filepath" >&2
    return
  fi

  if "$VERBOSE"; then
    printf 'CHECK: %s | age=%sh threshold=%sh\n' "$filepath" "$age_hours" "$threshold_hours" >&2
  fi

  if (( age_hours < threshold_hours )); then
    if "$VERBOSE"; then
      printf '  FRESH (%sh < %sh)\n' "$age_hours" "$threshold_hours" >&2
    fi
    return
  fi

  # File is stale; determine destination
  local dest_month dest_dir dest_path
  dest_month=$(date +%Y-%m)
  dest_dir="${AGED_ROOT}/${dest_month}"
  dest_path="${dest_dir}/${filename}"

  # Resolve destination collision
  if [[ -e "$dest_path" ]]; then
    local n=1
    while [[ -e "${dest_dir}/${filename}.conflict.${n}" ]]; do
      (( n++ )) || true
    done
    dest_path="${dest_dir}/${filename}.conflict.${n}"
    printf 'CONFLICT: %s renamed to %s\n' "$filename" "$(basename "$dest_path")" >&2
  fi

  # Relative paths for log (strip ANDREW_ROOT prefix + leading slash)
  local rel_orig="${filepath#"${ANDREW_ROOT}/"}"
  local rel_dest="${dest_path#"${ANDREW_ROOT}/"}"

  if "$DRY_RUN"; then
    printf 'DRY-RUN: would move %s -> %s (%sh >= %sh)\n' \
      "$filepath" "$dest_path" "$age_hours" "$threshold_hours" >&2
  else
    mkdir -p "$dest_dir"
    mv "$filepath" "$dest_path"
    update_status_frontmatter "$dest_path"
    if "$VERBOSE"; then printf '  AGED: moved to %s\n' "$dest_path" >&2; fi
  fi

  AGED_FILES_ORIG+=("$rel_orig")
  AGED_FILES_DEST+=("$rel_dest")
  AGED_FILES_SRC+=("$src_name")
  AGED_FILES_HOURS+=("$age_hours")
}

# ---------------------------------------------------------------------------
append_log_block() {
  # Args: $1 = run start epoch (integer)
  local start_epoch="$1"
  local end_epoch duration aged_count mode
  end_epoch=$(date +%s)
  duration=$(( end_epoch - start_epoch ))
  aged_count="${#AGED_FILES_ORIG[@]}"
  mode=$( "$DRY_RUN" && printf '%s' "dry-run" || printf '%s' "real" )

  # Bootstrap the log file if it does not exist
  if [[ ! -f "$LOG_PATH" ]]; then
    mkdir -p "$(dirname "$LOG_PATH")"
    cat > "$LOG_PATH" <<'HEADER'
# Inbox Aging Log

Per-run entries below. Each run appends one block.
HEADER
  fi

  {
    printf '\n'
    printf '## %s\n' "${RUN_START_ISO}"
    printf 'Mode: %s\n' "${mode}"
    printf 'Scanned: %d files across %d source folders\n' \
      "${SCANNED_COUNT}" "${FOLDERS_WITH_FILES}"
    printf 'Aged: %d files\n' "${aged_count}"
    printf 'Duration: %ds\n' "${duration}"

    if (( aged_count > 0 )); then
      printf '\n'
      printf '| Original path | Moved to | Source | Age (hours) |\n'
      printf '|---|---|---|---|\n'
      local i
      for (( i = 0; i < aged_count; i++ )); do
        printf '| %s | %s | %s | %d |\n' \
          "${AGED_FILES_ORIG[$i]}" \
          "${AGED_FILES_DEST[$i]}" \
          "${AGED_FILES_SRC[$i]}" \
          "${AGED_FILES_HOURS[$i]}"
      done
    elif "$DRY_RUN"; then
      printf '\n(no stale items)\n'
    fi
  } >> "$LOG_PATH"
}

# ---------------------------------------------------------------------------
main() {
  parse_args "$@"

  RUN_START_EPOCH=$(date +%s)
  RUN_START_ISO=$(date -u +%Y-%m-%dT%H:%M:%SZ)

  # Ensure aged root exists (required for lock file even in dry-run)
  mkdir -p "$AGED_ROOT"

  # Concurrency guard via flock on .aging.lock
  local lock_file="${AGED_ROOT}/.aging.lock"
  exec 9>"$lock_file"
  if ! flock -n 9; then
    printf 'Aging sweep already running (lock held). Exiting.\n' >&2
    exec 9>&-
    exit 0
  fi

  local src_names=("gmail" "manual" "brain-dump" "swarm-surface" "scheduled")
  local src_name src_dir threshold folder_file_count

  for src_name in "${src_names[@]}"; do
    src_dir="${INBOX_ROOT}/${src_name}"

    if [[ ! -d "$src_dir" ]]; then
      if "$VERBOSE"; then
        printf 'SKIP folder (absent): %s\n' "$src_dir" >&2
      fi
      continue
    fi

    threshold=$(threshold_for_source "$src_name")
    folder_file_count=0

    while IFS= read -r -d '' filepath; do
      (( SCANNED_COUNT++ )) || true
      (( folder_file_count++ )) || true
      age_one_file "$filepath" "$src_name" "$threshold"
    done < <(find "$src_dir" -type f -name "*.md" -print0)

    if (( folder_file_count > 0 )); then
      (( FOLDERS_WITH_FILES++ )) || true
    fi
  done

  append_log_block "$RUN_START_EPOCH"

  local aged_count="${#AGED_FILES_ORIG[@]}"
  local mode_label
  mode_label=$( "$DRY_RUN" && printf '%s' "[DRY-RUN] " || printf '%s' "" )
  printf '%sScan complete. Files scanned: %d. Files aged: %d.\n' \
    "${mode_label}" "${SCANNED_COUNT}" "${aged_count}" >&2

  flock -u 9
  exec 9>&-
}

main "$@"
