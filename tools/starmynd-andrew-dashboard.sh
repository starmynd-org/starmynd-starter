#!/usr/bin/env bash
# starmynd-andrew-dashboard.sh
# Cron-driven (every 15 min). Generates:
#   - starmynd-andrew/inbox/dashboard.md
#   - starmynd-andrew/swarms/INDEX.md  (warm-between-sync refresh)
#
# Usage:
#   starmynd-andrew-dashboard.sh                  # full regen (both files)
#   starmynd-andrew-dashboard.sh --help
#   starmynd-andrew-dashboard.sh --dashboard-only
#   starmynd-andrew-dashboard.sh --index-only
#   starmynd-andrew-dashboard.sh --dry-run
#   starmynd-andrew-dashboard.sh --verbose
#
# Env override: ANDREW_ROOT (default below)

set -euo pipefail

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
DEFAULT_ANDREW_ROOT="/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew"
ANDREW_ROOT="${ANDREW_ROOT:-${DEFAULT_ANDREW_ROOT}}"
SCRIPT_NAME="$(basename "$0")"

# ---------------------------------------------------------------------------
# Argument state
# ---------------------------------------------------------------------------
OPT_DASHBOARD=true
OPT_INDEX=true
OPT_DRY_RUN=false
OPT_VERBOSE=false

# ---------------------------------------------------------------------------
# parse_args
# ---------------------------------------------------------------------------
parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --help|-h)
        cat <<'EOF'
Usage: starmynd-andrew-dashboard.sh [OPTIONS]

Options:
  (none)              Full regen: inbox/dashboard.md and swarms/INDEX.md
  --dashboard-only    Regenerate inbox/dashboard.md only
  --index-only        Regenerate swarms/INDEX.md only
  --dry-run           Print what would be written; write nothing
  --verbose           Print per-file decisions to stderr
  --help              Show this help text

Environment:
  ANDREW_ROOT   Override workspace root (default: /mnt/.../starmynd-andrew)
EOF
        exit 0
        ;;
      --dashboard-only)
        OPT_DASHBOARD=true
        OPT_INDEX=false
        shift
        ;;
      --index-only)
        OPT_DASHBOARD=false
        OPT_INDEX=true
        shift
        ;;
      --dry-run)
        OPT_DRY_RUN=true
        shift
        ;;
      --verbose)
        OPT_VERBOSE=true
        shift
        ;;
      *)
        echo "${SCRIPT_NAME}: unknown option: $1" >&2
        echo "Run '${SCRIPT_NAME} --help' for usage." >&2
        exit 1
        ;;
    esac
  done
}

# ---------------------------------------------------------------------------
# log_verbose  -- print to stderr when --verbose is set
# ---------------------------------------------------------------------------
log_verbose() {
  if [[ "${OPT_VERBOSE}" == "true" ]]; then
    echo "[verbose] $*" >&2
  fi
}

# ---------------------------------------------------------------------------
# file_age_human  -- given a Unix timestamp return "3h", "2d", "12d 4h", or "unknown"
# ---------------------------------------------------------------------------
file_age_human() {
  local ts="$1"
  if [[ "${ts}" == "0" ]] || [[ -z "${ts}" ]]; then
    echo "unknown"
    return
  fi
  local now
  now="$(date +%s)"
  local diff=$(( now - ts ))
  if [[ ${diff} -lt 0 ]]; then diff=0; fi
  local hours=$(( diff / 3600 ))
  local days=$(( hours / 24 ))
  local rem_hours=$(( hours % 24 ))
  if [[ ${days} -gt 0 ]]; then
    if [[ ${rem_hours} -gt 0 ]]; then
      echo "${days}d ${rem_hours}h"
    else
      echo "${days}d"
    fi
  else
    echo "${hours}h"
  fi
}

# ---------------------------------------------------------------------------
# read_fm_field  -- extract a YAML frontmatter scalar field from a file
#   Usage: read_fm_field <file> <field>
#   Prints the raw value (unquoted) or "" if not found.
#   Only searches within the opening --- ... --- block.
# ---------------------------------------------------------------------------
read_fm_field() {
  local file="$1"
  local field="$2"
  # Extract between first pair of --- markers, then grep for the field.
  awk '
    /^---/ { if (in_fm) { exit } else { in_fm=1; next } }
    in_fm && /^'"${field}"':/ {
      sub(/^'"${field}"':[[:space:]]*/, "")
      # Strip surrounding quotes if present.
      gsub(/^["'"'"']|["'"'"']$/, "")
      print
      exit
    }
  ' "${file}"
}

# ---------------------------------------------------------------------------
# read_tags_field  -- extract a YAML array field (tags) from frontmatter
#   Returns comma-joined tags, or "".
# ---------------------------------------------------------------------------
read_tags_field() {
  local file="$1"
  # Handle both inline [a, b] and multi-line - item styles.
  awk '
    /^---/ { if (in_fm) { exit } else { in_fm=1; next } }
    in_fm && /^tags:/ {
      # Check for inline array: tags: [a, b, c]
      if (match($0, /\[.*\]/)) {
        s = substr($0, RSTART+1, RLENGTH-2)
        gsub(/[[:space:]]/, "", s)
        print s
        exit
      }
      # Otherwise: multi-line list follows. Fall through to collect items.
      in_tags=1
      next
    }
    in_fm && in_tags && /^[[:space:]]*-[[:space:]]/ {
      gsub(/^[[:space:]]*-[[:space:]]/, "")
      gsub(/[[:space:]]$/, "")
      if (result != "") result = result "," $0
      else result = $0
    }
    in_fm && in_tags && /^[^[:space:]-]/ { exit }
    END { if (result != "") print result }
  ' "${file}"
}

# ---------------------------------------------------------------------------
# get_file_mtime_ts  -- get file modification time as Unix timestamp
# ---------------------------------------------------------------------------
get_file_mtime_ts() {
  local file="$1"
  stat -c "%Y" "${file}" 2>/dev/null || echo "0"
}

# ---------------------------------------------------------------------------
# iso_to_ts  -- convert ISO 8601 datetime to Unix timestamp (best-effort)
#   Handles: 2026-04-24T09:00:00Z  and  2026-04-24 09:00:00
#   Returns 0 on failure.
# ---------------------------------------------------------------------------
iso_to_ts() {
  local iso="$1"
  if [[ -z "${iso}" ]]; then echo "0"; return; fi
  # Normalise: replace T with space, strip trailing Z
  local normalised
  normalised="$(echo "${iso}" | sed 's/T/ /; s/Z$//')"
  date -d "${normalised}" +%s 2>/dev/null || echo "0"
}

# ---------------------------------------------------------------------------
# escape_pipe  -- escape | characters in a string to avoid breaking MD tables
# ---------------------------------------------------------------------------
escape_pipe() {
  echo "$1" | sed 's/|/\\|/g'
}

# ---------------------------------------------------------------------------
# collapse_newlines  -- replace newlines/tabs with spaces, truncate to 80 chars
# ---------------------------------------------------------------------------
collapse_newlines() {
  echo "$1" | tr '\n\t' '  ' | cut -c1-80
}

# ---------------------------------------------------------------------------
# first_body_line  -- return first non-empty, non-frontmatter line
# ---------------------------------------------------------------------------
first_body_line() {
  local file="$1"
  local past_fm=false
  local in_fm=false
  while IFS= read -r line; do
    if [[ "${line}" == "---" ]]; then
      if [[ "${in_fm}" == "false" ]]; then
        in_fm=true
        continue
      else
        past_fm=true
        in_fm=false
        continue
      fi
    fi
    if [[ "${past_fm}" == "true" ]] && [[ -n "${line}" ]]; then
      # Strip markdown heading markers
      echo "${line}" | sed 's/^#\+[[:space:]]*//'
      return
    fi
    # If file has no frontmatter and we haven't seen ---, just emit first non-empty line
    if [[ "${in_fm}" == "false" ]] && [[ "${past_fm}" == "false" ]] && [[ -n "${line}" ]]; then
      echo "${line}" | sed 's/^#\+[[:space:]]*//'
      return
    fi
  done < "${file}"
  echo ""
}

# ---------------------------------------------------------------------------
# triage_hint  -- heuristic suggested triage based on source + tags
# ---------------------------------------------------------------------------
triage_hint() {
  local source="$1"
  local tags="$2"
  case "${source}" in
    swarm-surface|swarm_surface)
      echo "read handoff, respond to blocker"
      return
      ;;
    scheduled)
      echo "due soon, check date"
      return
      ;;
    brain-dump|brain_dump)
      echo "review, route or archive"
      return
      ;;
  esac
  # gmail with urgency tags
  if [[ "${source}" == "gmail" ]]; then
    if echo "${tags}" | grep -qiE 'invoice|billing|p0'; then
      echo "urgent: respond today"
      return
    fi
  fi
  echo "triage within 72h"
}

# ---------------------------------------------------------------------------
# collect_inbox_items  -- gather all inbox markdown files from active sources
#   Prints lines of: <filepath>\t<received_ts>
#   Sorted by received_ts descending.
# ---------------------------------------------------------------------------
collect_inbox_items() {
  local inbox="${ANDREW_ROOT}/inbox"
  local sources=(
    "gmail"
    "manual"
    "brain-dump"
    "swarm-surface"
    "scheduled"
  )

  local tmpfile
  tmpfile="$(mktemp)"
  # shellcheck disable=SC2064
  trap "rm -f '${tmpfile}'" RETURN

  for src in "${sources[@]}"; do
    local srcdir="${inbox}/${src}"
    if [[ ! -d "${srcdir}" ]]; then
      log_verbose "skip missing inbox source dir: ${srcdir}"
      continue
    fi
    while IFS= read -r f; do
      [[ -f "${f}" ]] || continue
      # Get received timestamp
      local received_raw
      received_raw="$(read_fm_field "${f}" "received_at")"
      if [[ -z "${received_raw}" ]]; then
        received_raw="$(read_fm_field "${f}" "captured_at")"
      fi
      local ts
      if [[ -n "${received_raw}" ]]; then
        ts="$(iso_to_ts "${received_raw}")"
      else
        ts="$(get_file_mtime_ts "${f}")"
      fi
      echo "${f}	${ts}"
    done < <(find "${srcdir}" -name "*.md" -type f 2>/dev/null)
  done > "${tmpfile}"

  # Sort by timestamp descending (field 2), items with ts=0 sink to bottom
  sort -t$'\t' -k2 -n -r "${tmpfile}"
}

# ---------------------------------------------------------------------------
# collect_aged_items  -- gather inbox/aged/**/*.md (exclude aging-log.md)
#   Prints lines of: <filepath>\t<received_ts>
# ---------------------------------------------------------------------------
collect_aged_items() {
  local aged_dir="${ANDREW_ROOT}/inbox/aged"
  if [[ ! -d "${aged_dir}" ]]; then
    return
  fi

  local tmpfile
  tmpfile="$(mktemp)"
  # shellcheck disable=SC2064
  trap "rm -f '${tmpfile}'" RETURN

  while IFS= read -r f; do
    [[ -f "${f}" ]] || continue
    [[ "$(basename "${f}")" == "aging-log.md" ]] && continue
    local received_raw
    received_raw="$(read_fm_field "${f}" "received_at")"
    if [[ -z "${received_raw}" ]]; then
      received_raw="$(read_fm_field "${f}" "captured_at")"
    fi
    local ts
    if [[ -n "${received_raw}" ]]; then
      ts="$(iso_to_ts "${received_raw}")"
    else
      ts="$(get_file_mtime_ts "${f}")"
    fi
    echo "${f}	${ts}"
  done < <(find "${aged_dir}" -name "*.md" -type f 2>/dev/null) > "${tmpfile}"

  sort -t$'\t' -k2 -n -r "${tmpfile}"
}

# ---------------------------------------------------------------------------
# emit_active_rows  -- print markdown table rows for active inbox items
#   Reads from stdin: lines of <filepath>\t<ts>
# ---------------------------------------------------------------------------
emit_active_rows() {
  while IFS=$'\t' read -r fpath ts; do
    [[ -f "${fpath}" ]] || continue

    # Received display
    local received_raw
    received_raw="$(read_fm_field "${fpath}" "received_at")"
    if [[ -z "${received_raw}" ]]; then
      received_raw="$(read_fm_field "${fpath}" "captured_at")"
    fi
    local received_display
    if [[ -n "${received_raw}" ]]; then
      # Format: YYYY-MM-DD HH:MM (strip seconds and timezone)
      received_display="$(echo "${received_raw}" | sed 's/T/ /; s/:[0-9][0-9]Z\?$//')"
    elif [[ "${ts}" != "0" ]]; then
      received_display="$(date -d "@${ts}" "+%Y-%m-%d %H:%M" 2>/dev/null || echo "unknown")"
    else
      received_display="unknown"
    fi

    # Age
    local age
    age="$(file_age_human "${ts}")"

    # Source: frontmatter source_type or derive from parent folder
    local source
    source="$(read_fm_field "${fpath}" "source_type")"
    if [[ -z "${source}" ]]; then
      source="$(basename "$(dirname "${fpath}")")"
    fi

    # Summary: title or summary field, else first body line
    local summary
    summary="$(read_fm_field "${fpath}" "title")"
    if [[ -z "${summary}" ]]; then
      summary="$(read_fm_field "${fpath}" "summary")"
    fi
    if [[ -z "${summary}" ]]; then
      summary="$(first_body_line "${fpath}")"
    fi
    summary="$(collapse_newlines "${summary}")"
    summary="$(escape_pipe "${summary}")"

    # Tags
    local tags
    tags="$(read_tags_field "${fpath}")"
    tags="$(escape_pipe "${tags}")"

    # Suggested triage
    local triage
    triage="$(triage_hint "${source}" "${tags}")"

    echo "| ${received_display} | ${age} | ${source} | ${summary} | ${tags} | ${triage} |"
  done
}

# ---------------------------------------------------------------------------
# emit_aged_rows  -- print markdown table rows for aged inbox items
#   Reads from stdin: lines of <filepath>\t<ts>
# ---------------------------------------------------------------------------
emit_aged_rows() {
  while IFS=$'\t' read -r fpath ts; do
    [[ -f "${fpath}" ]] || continue

    local received_raw
    received_raw="$(read_fm_field "${fpath}" "received_at")"
    if [[ -z "${received_raw}" ]]; then
      received_raw="$(read_fm_field "${fpath}" "captured_at")"
    fi
    local received_display
    if [[ -n "${received_raw}" ]]; then
      received_display="$(echo "${received_raw}" | sed 's/T/ /; s/:[0-9][0-9]Z\?$//')"
    elif [[ "${ts}" != "0" ]]; then
      received_display="$(date -d "@${ts}" "+%Y-%m-%d %H:%M" 2>/dev/null || echo "unknown")"
    else
      received_display="unknown"
    fi

    local age
    age="$(file_age_human "${ts}")"

    local source
    source="$(read_fm_field "${fpath}" "source_type")"
    if [[ -z "${source}" ]]; then
      source="$(basename "$(dirname "${fpath}")")"
    fi

    local summary
    summary="$(read_fm_field "${fpath}" "title")"
    if [[ -z "${summary}" ]]; then
      summary="$(read_fm_field "${fpath}" "summary")"
    fi
    if [[ -z "${summary}" ]]; then
      summary="$(first_body_line "${fpath}")"
    fi
    summary="$(collapse_newlines "${summary}")"
    summary="$(escape_pipe "${summary}")"

    local tags
    tags="$(read_tags_field "${fpath}")"
    tags="$(escape_pipe "${tags}")"

    echo "| ${received_display} | ${age} | ${source} | ${summary} | ${tags} |"
  done
}

# ---------------------------------------------------------------------------
# build_dashboard  -- generate inbox/dashboard.md content and write (or print)
# ---------------------------------------------------------------------------
build_dashboard() {
  local inbox_dir="${ANDREW_ROOT}/inbox"
  local out_file="${inbox_dir}/dashboard.md"
  local now_iso
  now_iso="$(date -u "+%Y-%m-%dT%H:%M:%SZ")"

  log_verbose "collecting active inbox items..."

  # Collect active items into temp file
  local active_tmp
  active_tmp="$(mktemp)"
  local aged_tmp
  aged_tmp="$(mktemp)"
  # shellcheck disable=SC2064
  trap "rm -f '${active_tmp}' '${aged_tmp}'" RETURN
  collect_inbox_items > "${active_tmp}"

  local active_count
  active_count="$(wc -l < "${active_tmp}")"
  # Strip trailing whitespace in count
  active_count="${active_count// /}"

  log_verbose "active items: ${active_count}"

  # Collect aged items
  collect_aged_items > "${aged_tmp}"
  local aged_count
  aged_count="$(wc -l < "${aged_tmp}")"
  aged_count="${aged_count// /}"

  log_verbose "aged items: ${aged_count}"

  # Build content
  local content
  content="$(cat <<EOF
---
title: "Inbox Dashboard"
generated_at: "${now_iso}"
inbox_count: ${active_count}
aged_count: ${aged_count}
---

<!-- AUTO-GENERATED by ${SCRIPT_NAME}. Do not hand-edit; changes will be lost on the next run. -->

# Inbox Dashboard

Generated: ${now_iso} | Active: ${active_count} | Aged: ${aged_count}

## Active Inbox

| Received | Age | Source | Summary | Tags | Suggested triage |
|----------|-----|--------|---------|------|-----------------|
EOF
)"

  # Append active rows
  if [[ "${active_count}" -gt 0 ]]; then
    local rows
    rows="$(emit_active_rows < "${active_tmp}")"
    content="${content}
${rows}"
  fi

  content="${content}

## Aged (needs decision)

| Received | Age | Source | Summary | Tags |
|----------|-----|--------|---------|------|"

  # Append aged rows
  if [[ "${aged_count}" -gt 0 ]]; then
    local aged_rows
    aged_rows="$(emit_aged_rows < "${aged_tmp}")"
    content="${content}
${aged_rows}"
  fi

  content="${content}
"

  if [[ "${OPT_DRY_RUN}" == "true" ]]; then
    echo "=== DRY RUN: would write ${out_file} ==="
    echo "${content}"
    return
  fi

  mkdir -p "${inbox_dir}"
  echo "${content}" > "${out_file}"
  log_verbose "wrote ${out_file}"
  echo "dashboard: ${out_file} (active=${active_count}, aged=${aged_count})"
}

# ---------------------------------------------------------------------------
# collect_swarm_folders  -- list swarm state buckets and their brief paths
#   Prints lines: <state>\t<slug>\t<brief_path>
# ---------------------------------------------------------------------------
collect_swarm_folders() {
  local swarms_src="${ANDREW_ROOT}/swarms"
  local states=("active" "scoped" "completed")

  for state in "${states[@]}"; do
    local state_dir="${swarms_src}/${state}"
    if [[ ! -d "${state_dir}" ]]; then
      log_verbose "skip missing projected swarms dir: ${state_dir}"
      continue
    fi
    while IFS= read -r brief; do
      [[ -f "${brief}" ]] || continue
      local slug
      slug="$(basename "$(dirname "${brief}")")"
      echo "${state}	${slug}	${brief}"
    done < <(find "${state_dir}" -maxdepth 2 -name "00-brief.md" -type f 2>/dev/null)
  done
}

# ---------------------------------------------------------------------------
# emit_index_rows_active  -- print Active section rows from brief frontmatter
#   Reads stdin: lines of <state>\t<slug>\t<brief_path> filtered to active
# ---------------------------------------------------------------------------
emit_index_rows_active() {
  while IFS=$'\t' read -r state slug brief; do
    local id title priority status wave blocker
    id="$(read_fm_field "${brief}" "swarm_id")"
    [[ -z "${id}" ]] && id="$(read_fm_field "${brief}" "id")"
    [[ -z "${id}" ]] && id="${slug}"
    title="$(read_fm_field "${brief}" "title")"
    [[ -z "${title}" ]] && title="${slug}"
    priority="$(read_fm_field "${brief}" "priority")"
    [[ -z "${priority}" ]] && priority=""
    status="$(read_fm_field "${brief}" "status")"
    [[ -z "${status}" ]] && status="active"
    # Wave: try to detect from last wave folder or from frontmatter
    wave="$(read_fm_field "${brief}" "current_wave")"
    [[ -z "${wave}" ]] && wave=""
    blocker="$(read_fm_field "${brief}" "blocker")"
    [[ -z "${blocker}" ]] && blocker=""

    title="$(escape_pipe "${title}")"
    echo "| ${id} | ${title} | ${priority} | ${status} | ${wave} | ${blocker} |"
    log_verbose "  active row: ${id} - ${title}"
  done
}

# ---------------------------------------------------------------------------
# emit_index_rows_scoped
# ---------------------------------------------------------------------------
emit_index_rows_scoped() {
  while IFS=$'\t' read -r state slug brief; do
    local id title priority depends_on hours
    id="$(read_fm_field "${brief}" "swarm_id")"
    [[ -z "${id}" ]] && id="$(read_fm_field "${brief}" "id")"
    [[ -z "${id}" ]] && id="${slug}"
    title="$(read_fm_field "${brief}" "title")"
    [[ -z "${title}" ]] && title="${slug}"
    priority="$(read_fm_field "${brief}" "priority")"
    depends_on="$(read_fm_field "${brief}" "depends_on")"
    [[ -z "${depends_on}" ]] && depends_on=""
    hours="$(read_fm_field "${brief}" "estimated_duration_hours")"
    [[ -z "${hours}" ]] && hours=""

    title="$(escape_pipe "${title}")"
    depends_on="$(escape_pipe "${depends_on}")"
    echo "| ${id} | ${title} | ${priority} | ${depends_on} | ${hours} |"
    log_verbose "  scoped row: ${id} - ${title}"
  done
}

# ---------------------------------------------------------------------------
# emit_index_rows_completed
# ---------------------------------------------------------------------------
emit_index_rows_completed() {
  while IFS=$'\t' read -r state slug brief; do
    local id title verdict closed artifact
    id="$(read_fm_field "${brief}" "swarm_id")"
    [[ -z "${id}" ]] && id="$(read_fm_field "${brief}" "id")"
    [[ -z "${id}" ]] && id="${slug}"
    title="$(read_fm_field "${brief}" "title")"
    [[ -z "${title}" ]] && title="${slug}"
    verdict="$(read_fm_field "${brief}" "verdict")"
    [[ -z "${verdict}" ]] && verdict=""
    closed="$(read_fm_field "${brief}" "date_closed")"
    [[ -z "${closed}" ]] && closed="$(read_fm_field "${brief}" "date")"
    [[ -z "${closed}" ]] && closed=""
    # Key artifact: try summary description field
    artifact="$(read_fm_field "${brief}" "key_artifact")"
    [[ -z "${artifact}" ]] && artifact=""

    title="$(escape_pipe "${title}")"
    artifact="$(escape_pipe "${artifact}")"
    echo "| ${id} | ${title} | ${verdict} | ${closed} | ${artifact} |"
    log_verbose "  completed row: ${id} - ${title}"
  done
}

# ---------------------------------------------------------------------------
# build_index  -- generate swarms/INDEX.md
# ---------------------------------------------------------------------------
build_index() {
  local swarms_dir="${ANDREW_ROOT}/swarms"

  if [[ ! -d "${swarms_dir}" ]]; then
    echo "${SCRIPT_NAME}: projected swarms folder absent (${swarms_dir}); skipping INDEX.md" >&2
    return 0
  fi

  local out_file="${swarms_dir}/INDEX.md"
  local now_iso
  now_iso="$(date -u "+%Y-%m-%dT%H:%M:%SZ")"

  log_verbose "collecting swarm folders from projected tree: ${swarms_dir}"

  # Gather all briefs, split by state
  local all_tmp active_tmp scoped_tmp completed_tmp
  all_tmp="$(mktemp)"
  active_tmp="$(mktemp)"
  scoped_tmp="$(mktemp)"
  completed_tmp="$(mktemp)"
  # shellcheck disable=SC2064
  trap "rm -f '${all_tmp}' '${active_tmp}' '${scoped_tmp}' '${completed_tmp}'" RETURN

  collect_swarm_folders > "${all_tmp}"

  grep "^active	" "${all_tmp}" > "${active_tmp}" || true
  grep "^scoped	" "${all_tmp}" > "${scoped_tmp}" || true
  grep "^completed	" "${all_tmp}" > "${completed_tmp}" || true

  local n_active n_scoped n_completed
  n_active="$(wc -l < "${active_tmp}")"
  n_scoped="$(wc -l < "${scoped_tmp}")"
  n_completed="$(wc -l < "${completed_tmp}")"
  n_active="${n_active// /}"
  n_scoped="${n_scoped// /}"
  n_completed="${n_completed// /}"

  log_verbose "INDEX: active=${n_active} scoped=${n_scoped} completed=${n_completed}"

  # Build content
  local content
  content="# Swarms Index

Last refreshed: ${now_iso}
Projection version: 1.0

## Active (${n_active} swarms)

| ID | Title | Priority | Status | Wave | Blocker |
|----|-------|----------|--------|------|---------|"

  if [[ "${n_active}" -gt 0 ]]; then
    local active_rows
    active_rows="$(emit_index_rows_active < "${active_tmp}")"
    content="${content}
${active_rows}"
  fi

  content="${content}

## Scoped (${n_scoped} swarms)

| ID | Title | Priority | Depends On | Estimated Hours |
|----|-------|----------|------------|-----------------|"

  if [[ "${n_scoped}" -gt 0 ]]; then
    local scoped_rows
    scoped_rows="$(emit_index_rows_scoped < "${scoped_tmp}")"
    content="${content}
${scoped_rows}"
  fi

  content="${content}

## Completed (${n_completed} swarms)

| ID | Title | Verdict | Closed | Key Artifact |
|----|-------|---------|--------|--------------|"

  if [[ "${n_completed}" -gt 0 ]]; then
    local completed_rows
    completed_rows="$(emit_index_rows_completed < "${completed_tmp}")"
    content="${content}
${completed_rows}"
  fi

  content="${content}
"

  if [[ "${OPT_DRY_RUN}" == "true" ]]; then
    echo "=== DRY RUN: would write ${out_file} ==="
    echo "${content}"
    return
  fi

  echo "${content}" > "${out_file}"
  log_verbose "wrote ${out_file}"
  echo "index: ${out_file} (active=${n_active}, scoped=${n_scoped}, completed=${n_completed})"
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
  parse_args "$@"

  log_verbose "ANDREW_ROOT=${ANDREW_ROOT}"
  log_verbose "dashboard=${OPT_DASHBOARD} index=${OPT_INDEX} dry-run=${OPT_DRY_RUN}"

  if [[ "${OPT_DASHBOARD}" == "true" ]]; then
    build_dashboard
  fi

  if [[ "${OPT_INDEX}" == "true" ]]; then
    build_index
  fi
}

main "$@"
