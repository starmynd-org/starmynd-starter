#!/usr/bin/env bash
# starmynd-andrew-sync.sh
# Implements SWARMS-SYNC-CONTRACT.md Section 6A manual command.
# Full regeneration of starmynd-andrew/swarms/ projection from Repos/swarms/.
#
# Usage:
#   starmynd-andrew-sync.sh               # full sync
#   starmynd-andrew-sync.sh --help
#   starmynd-andrew-sync.sh --dry-run     # enumerate, log counts, no writes
#   starmynd-andrew-sync.sh --verbose     # per-file decisions
#
# Env overrides:
#   ANDREW_ROOT   (default: /mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew)
#   SWARMS_ROOT   (default: /mnt/c/Users/warne/Documents/life-os/Repos/swarms)

set -euo pipefail

# ---------------------------------------------------------------------------
# Defaults
# ---------------------------------------------------------------------------
ANDREW_ROOT="${ANDREW_ROOT:-/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew}"
SWARMS_ROOT="${SWARMS_ROOT:-/mnt/c/Users/warne/Documents/life-os/Repos/swarms}"

SCRIPT_NAME="starmynd-andrew-sync.sh"
PROJECTION_VERSION="1.0"
LOCK_TIMEOUT_MINUTES=15

# Derived paths
SWARMS_HUB="${SWARMS_ROOT}/swarms"
COMMANDER_DIR="${SWARMS_ROOT}/commander"
PROJECTION="${ANDREW_ROOT}/swarms"
STAGING="${ANDREW_ROOT}/.swarms-staging"
LOCK_FILE="${PROJECTION}/.projection-lock"
REFRESH_LOG="${PROJECTION}/REFRESH-LOG.md"

# CLI state
DRY_RUN=0
VERBOSE=0

# Counters
COUNT_PROJECTED=0
COUNT_SKIPPED=0
COUNT_REMOVED=0

# Timing
START_TS=""
START_EPOCH=0

# ---------------------------------------------------------------------------
# parse_args
# ---------------------------------------------------------------------------
parse_args() {
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --help)
                print_help
                exit 0
                ;;
            --dry-run)
                DRY_RUN=1
                ;;
            --verbose)
                VERBOSE=1
                ;;
            *)
                echo "Unknown option: $1" >&2
                print_help >&2
                exit 1
                ;;
        esac
        shift
    done
}

print_help() {
    cat <<'EOF'
starmynd-andrew-sync.sh -- Swarms projection refresh

USAGE:
  starmynd-andrew-sync.sh               Full sync
  starmynd-andrew-sync.sh --dry-run     Enumerate counts only; no writes
  starmynd-andrew-sync.sh --verbose     Print per-file decisions
  starmynd-andrew-sync.sh --help        Show this message

ENV:
  ANDREW_ROOT   Override destination workspace root
  SWARMS_ROOT   Override source swarms repo root
EOF
}

# ---------------------------------------------------------------------------
# Logging helpers
# ---------------------------------------------------------------------------
log_info() {
    echo "[INFO] $*"
}

log_warn() {
    echo "[WARN] $*" >&2
}

log_verbose() {
    if [[ "${VERBOSE}" -eq 1 ]]; then
        echo "[VERB] $*"
    fi
}

# ---------------------------------------------------------------------------
# iso_now: print current UTC timestamp in ISO 8601 format
# ---------------------------------------------------------------------------
iso_now() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

epoch_now() {
    date +%s
}

# ---------------------------------------------------------------------------
# check_lock: detect stale locks; exit 1 if fresh lock held by another process
# ---------------------------------------------------------------------------
check_lock() {
    if [[ ! -f "${LOCK_FILE}" ]]; then
        return 0
    fi

    local lock_pid
    lock_pid="$(head -1 "${LOCK_FILE}" 2>/dev/null || true)"

    # Check if the PID is still running
    if [[ -n "${lock_pid}" ]] && kill -0 "${lock_pid}" 2>/dev/null; then
        # PID is alive; check mtime to decide if it is stale
        local lock_mtime
        lock_mtime="$(stat -c %Y "${LOCK_FILE}" 2>/dev/null || echo 0)"
        local now_epoch
        now_epoch="$(epoch_now)"
        local age_seconds=$(( now_epoch - lock_mtime ))
        local threshold=$(( LOCK_TIMEOUT_MINUTES * 60 ))

        if [[ "${age_seconds}" -lt "${threshold}" ]]; then
            echo "Refresh already in progress (PID: ${lock_pid}). Abort." >&2
            return 1
        else
            log_warn "Lock file is older than ${LOCK_TIMEOUT_MINUTES} minutes but PID ${lock_pid} is still running. Proceeding with caution."
        fi
    else
        # PID not running; stale lock
        local lock_mtime
        lock_mtime="$(stat -c %Y "${LOCK_FILE}" 2>/dev/null || echo 0)"
        local now_epoch
        now_epoch="$(epoch_now)"
        local age_seconds=$(( now_epoch - lock_mtime ))
        log_warn "Stale lock detected (PID ${lock_pid} not running, age ${age_seconds}s). Reclaiming."
        rm -f "${LOCK_FILE}"
    fi

    return 0
}

# ---------------------------------------------------------------------------
# acquire_lock: atomic noclobber create
# ---------------------------------------------------------------------------
acquire_lock() {
    mkdir -p "${PROJECTION}"
    local ts
    ts="$(iso_now)"
    # noclobber: fails if file already exists
    if ( set -C; printf '%s\n%s\n%s\n' "$$" "${ts}" "${SCRIPT_NAME}" > "${LOCK_FILE}" ) 2>/dev/null; then
        return 0
    else
        echo "Failed to acquire lock (race condition). Abort." >&2
        return 1
    fi
}

# ---------------------------------------------------------------------------
# release_lock: registered in trap; safe to call multiple times
# ---------------------------------------------------------------------------
release_lock() {
    rm -f "${LOCK_FILE}"
}

# ---------------------------------------------------------------------------
# derive_slug: strip leading YYYY-MM-DD- prefix from folder name
# ---------------------------------------------------------------------------
derive_slug() {
    local folder_name="$1"
    echo "${folder_name}" | sed 's/^[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}-//'
}

# ---------------------------------------------------------------------------
# should_project: return 0 if the basename is projectable per rows 1-15
#   $1 = basename of the file
# ---------------------------------------------------------------------------
should_project() {
    local fname="$1"
    case "${fname}" in
        00-brief.md)       return 0 ;;
        SUMMARY.md)        return 0 ;;
        HANDOFF-*.md)      return 0 ;;
        *)                 return 1 ;;
    esac
}

# ---------------------------------------------------------------------------
# inject_frontmatter: inject projected_at, projected_source_path, projection_version
#   $1 = source file path
#   $2 = destination file path
#   $3 = ISO timestamp
#   $4 = override state label for frontmatter mutation (optional; used for completed-wave-0 fold)
# ---------------------------------------------------------------------------
inject_frontmatter() {
    local src="$1"
    local dst="$2"
    local ts="$3"
    local state_label="${4:-}"

    local new_fm_fields
    new_fm_fields="projected_at: \"${ts}\"
projected_source_path: \"${src}\"
projection_version: \"${PROJECTION_VERSION}\""

    # Optionally mutate state field for completed-wave-0 -> scoped fold
    if [[ -n "${state_label}" ]]; then
        new_fm_fields="state: \"${state_label}\"
${new_fm_fields}"
    fi

    # Check if file starts with a YAML frontmatter block (--- on line 1)
    local first_line
    first_line="$(head -1 "${src}")"

    if [[ "${first_line}" == "---" ]]; then
        # Inject before the closing ---
        # Strategy: find the SECOND occurrence of ^--- (closing) and insert before it
        awk -v fields="${new_fm_fields}" '
            /^---/ && NR > 1 && !inserted {
                print fields
                inserted = 1
            }
            { print }
        ' "${src}" > "${dst}"
    else
        # No frontmatter; prepend a new block
        {
            printf -- '---\n'
            printf '%s\n' "${new_fm_fields}"
            printf -- '---\n'
            cat "${src}"
        } > "${dst}"
    fi
}

# ---------------------------------------------------------------------------
# project_file: copy a single file into staging with frontmatter mutation
#   $1 = source absolute path
#   $2 = destination absolute path (inside staging)
#   $3 = ISO timestamp
#   $4 = optional state override label
# ---------------------------------------------------------------------------
project_file() {
    local src="$1"
    local dst="$2"
    local ts="$3"
    local state_label="${4:-}"

    mkdir -p "$(dirname "${dst}")"
    inject_frontmatter "${src}" "${dst}" "${ts}" "${state_label}"
    COUNT_PROJECTED=$(( COUNT_PROJECTED + 1 ))
    log_verbose "PROJECTED  ${src}"
    log_verbose "       ->  ${dst}"
}

# ---------------------------------------------------------------------------
# process_swarm_folder: enumerate projectable files in a source swarm folder
#   $1 = source swarm folder (absolute)
#   $2 = destination state bucket inside staging (e.g. staging/active)
#   $3 = ISO timestamp
#   $4 = optional state override label for frontmatter
# ---------------------------------------------------------------------------
process_swarm_folder() {
    local src_folder="$1"
    local dst_bucket="$2"
    local ts="$3"
    local state_label="${4:-}"

    local folder_name
    folder_name="$(basename "${src_folder}")"
    local slug
    slug="$(derive_slug "${folder_name}")"

    local dst_folder="${dst_bucket}/${slug}"
    local has_projectable=0

    # Find files at depth 1 only (direct children, not wave subfolders)
    local f
    while IFS= read -r f; do
        local fname
        fname="$(basename "${f}")"
        if should_project "${fname}"; then
            if [[ "${DRY_RUN}" -eq 1 ]]; then
                COUNT_PROJECTED=$(( COUNT_PROJECTED + 1 ))
                log_verbose "DRY-RUN WOULD PROJECT  ${f}"
            else
                project_file "${f}" "${dst_folder}/${fname}" "${ts}" "${state_label}"
            fi
            has_projectable=1
        else
            # Check for HANDOFF-*.md glob (should_project handles it but be explicit)
            COUNT_SKIPPED=$(( COUNT_SKIPPED + 1 ))
            log_verbose "SKIP  ${f}"
        fi
    done < <(find "${src_folder}" -maxdepth 1 -type f -name "*.md" 2>/dev/null | sort)

    if [[ "${has_projectable}" -eq 0 ]]; then
        log_verbose "NO PROJECTABLE FILES in ${src_folder} -- skipping folder"
    fi
}

# ---------------------------------------------------------------------------
# process_bucket: iterate all swarm folders in one state bucket
#   $1 = source bucket path (e.g. Repos/swarms/swarms/active)
#   $2 = staging state bucket path
#   $3 = ISO timestamp
#   $4 = optional state label override for frontmatter
# ---------------------------------------------------------------------------
process_bucket() {
    local src_bucket="$1"
    local dst_bucket="$2"
    local ts="$3"
    local state_label="${4:-}"

    if [[ ! -d "${src_bucket}" ]]; then
        log_verbose "Bucket absent: ${src_bucket} -- skipping"
        return 0
    fi

    local swarm_dir
    while IFS= read -r swarm_dir; do
        process_swarm_folder "${swarm_dir}" "${dst_bucket}" "${ts}" "${state_label}"
    done < <(find "${src_bucket}" -maxdepth 1 -mindepth 1 -type d | sort)
}

# ---------------------------------------------------------------------------
# get_source_commit: short git SHA of SWARMS_ROOT or "N/A"
# ---------------------------------------------------------------------------
get_source_commit() {
    local sha
    sha="$(git -C "${SWARMS_ROOT}" rev-parse --short HEAD 2>/dev/null || echo "N/A")"
    echo "${sha}"
}

# ---------------------------------------------------------------------------
# extract_fm_field: read a YAML frontmatter field value from a file
#   $1 = file path
#   $2 = field name (e.g. "title", "priority")
# ---------------------------------------------------------------------------
extract_fm_field() {
    local fpath="$1"
    local field="$2"
    local val
    # Match field at start of line within frontmatter (between first pair of ---)
    val="$(awk -v field="${field}" '
        /^---/ { fm_count++; next }
        fm_count == 1 {
            if ($0 ~ "^" field ":") {
                sub("^" field ":[ \t]*", "")
                gsub(/^"/, ""); gsub(/"$/, "")
                print
                exit
            }
        }
        fm_count >= 2 { exit }
    ' "${fpath}" 2>/dev/null || true)"
    echo "${val:-}"
}

# ---------------------------------------------------------------------------
# generate_index: build INDEX.md from staging tree
#   $1 = staging path
#   $2 = ISO timestamp
# ---------------------------------------------------------------------------
generate_index() {
    local staging="$1"
    local ts="$2"
    local index_path="${staging}/INDEX.md"

    {
        printf '# Swarms Index\n\n'
        printf 'Last refreshed: %s\n' "${ts}"
        printf 'Projection version: %s\n\n' "${PROJECTION_VERSION}"

        # Active
        local active_count=0
        local active_rows=""
        if [[ -d "${staging}/active" ]]; then
            local slug_dir
            while IFS= read -r slug_dir; do
                local brief="${slug_dir}/00-brief.md"
                if [[ ! -f "${brief}" ]]; then
                    continue
                fi
                local id title priority status wave blocker
                id="$(extract_fm_field "${brief}" "swarm_id")"
                [[ -z "${id}" ]] && id="$(extract_fm_field "${brief}" "id")"
                [[ -z "${id}" ]] && id="-"
                title="$(extract_fm_field "${brief}" "title")"
                [[ -z "${title}" ]] && title="$(basename "${slug_dir}")"
                priority="$(extract_fm_field "${brief}" "priority")"
                [[ -z "${priority}" ]] && priority="-"
                status="$(extract_fm_field "${brief}" "status")"
                [[ -z "${status}" ]] && status="-"
                wave="$(extract_fm_field "${brief}" "wave")"
                [[ -z "${wave}" ]] && wave="-"
                blocker="$(extract_fm_field "${brief}" "blocker")"
                [[ -z "${blocker}" ]] && blocker="-"
                active_rows="${active_rows}| ${id} | ${title} | ${priority} | ${status} | ${wave} | ${blocker} |"$'\n'
                active_count=$(( active_count + 1 ))
            done < <(find "${staging}/active" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
        fi

        printf '## Active (%d swarms)\n\n' "${active_count}"
        printf '| ID | Title | Priority | Status | Wave | Blocker |\n'
        printf '|----|-------|----------|--------|------|---------|\n'
        if [[ -n "${active_rows}" ]]; then
            printf '%s' "${active_rows}"
        fi
        printf '\n'

        # Scoped
        local scoped_count=0
        local scoped_rows=""
        if [[ -d "${staging}/scoped" ]]; then
            local slug_dir
            while IFS= read -r slug_dir; do
                local brief="${slug_dir}/00-brief.md"
                if [[ ! -f "${brief}" ]]; then
                    continue
                fi
                local id title priority depends_on est_hours
                id="$(extract_fm_field "${brief}" "swarm_id")"
                [[ -z "${id}" ]] && id="$(extract_fm_field "${brief}" "id")"
                [[ -z "${id}" ]] && id="-"
                title="$(extract_fm_field "${brief}" "title")"
                [[ -z "${title}" ]] && title="$(basename "${slug_dir}")"
                priority="$(extract_fm_field "${brief}" "priority")"
                [[ -z "${priority}" ]] && priority="-"
                depends_on="$(extract_fm_field "${brief}" "depends_on")"
                [[ -z "${depends_on}" ]] && depends_on="-"
                est_hours="$(extract_fm_field "${brief}" "estimated_duration_hours")"
                [[ -z "${est_hours}" ]] && est_hours="-"
                scoped_rows="${scoped_rows}| ${id} | ${title} | ${priority} | ${depends_on} | ${est_hours} |"$'\n'
                scoped_count=$(( scoped_count + 1 ))
            done < <(find "${staging}/scoped" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
        fi

        printf '## Scoped (%d swarms)\n\n' "${scoped_count}"
        printf '| ID | Title | Priority | Depends On | Estimated Hours |\n'
        printf '|----|-------|----------|------------|-----------------|\n'
        if [[ -n "${scoped_rows}" ]]; then
            printf '%s' "${scoped_rows}"
        fi
        printf '\n'

        # Completed
        local completed_count=0
        local completed_rows=""
        if [[ -d "${staging}/completed" ]]; then
            local slug_dir
            while IFS= read -r slug_dir; do
                local brief summary_path verdict closed key_artifact
                local id title
                brief="${slug_dir}/00-brief.md"
                summary_path="${slug_dir}/SUMMARY.md"
                if [[ ! -f "${brief}" ]]; then
                    continue
                fi

                id="$(extract_fm_field "${brief}" "swarm_id")"
                [[ -z "${id}" ]] && id="$(extract_fm_field "${brief}" "id")"
                [[ -z "${id}" ]] && id="-"
                title="$(extract_fm_field "${brief}" "title")"
                [[ -z "${title}" ]] && title="$(basename "${slug_dir}")"

                verdict="-"
                closed="-"
                key_artifact="-"
                if [[ -f "${summary_path}" ]]; then
                    verdict="$(extract_fm_field "${summary_path}" "verdict")"
                    [[ -z "${verdict}" ]] && verdict="-"
                    closed="$(extract_fm_field "${summary_path}" "date_closed")"
                    [[ -z "${closed}" ]] && closed="$(extract_fm_field "${summary_path}" "closed")"
                    [[ -z "${closed}" ]] && closed="-"
                    key_artifact="$(extract_fm_field "${summary_path}" "key_artifact")"
                    [[ -z "${key_artifact}" ]] && key_artifact="-"
                fi
                completed_rows="${completed_rows}| ${id} | ${title} | ${verdict} | ${closed} | ${key_artifact} |"$'\n'
                completed_count=$(( completed_count + 1 ))
            done < <(find "${staging}/completed" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
        fi

        printf '## Completed (%d swarms)\n\n' "${completed_count}"
        printf '| ID | Title | Verdict | Closed | Key Artifact |\n'
        printf '|----|-------|---------|--------|--------------|\n'
        if [[ -n "${completed_rows}" ]]; then
            printf '%s' "${completed_rows}"
        fi
        printf '\n'
    } > "${index_path}"

    log_verbose "Generated INDEX.md"
}

# ---------------------------------------------------------------------------
# generate_readme: write README.md with read-only warning banner
#   $1 = destination path (the actual README.md file)
#   $2 = ISO timestamp
#   $3 = source commit SHA
#   $4 = template source path (used for reference only; we inline the template)
# ---------------------------------------------------------------------------
generate_readme() {
    local dst="$1"
    local ts="$2"
    local commit_sha="$3"

    cat > "${dst}" <<EOF
> **READ-ONLY PROJECTION. DO NOT EDIT FILES IN THIS FOLDER.**
>
> This folder is auto-generated by \`${SCRIPT_NAME}\`. Any edits you make here will
> be overwritten on the next refresh. To change a swarm brief, HANDOFF note, or
> COMMANDER status, edit the source file at:
>
>     ${SWARMS_ROOT}/
>
> Then run \`${SCRIPT_NAME}\` to update this projection.
>
> Last refreshed: ${ts}
> Source commit: ${commit_sha}
> Projection version: ${PROJECTION_VERSION}
EOF

    log_verbose "Generated README.md"
}

# ---------------------------------------------------------------------------
# append_log: append a run entry to REFRESH-LOG.md
#   $1  = log file path
#   $2  = status: ok | error | skipped
#   $3  = ISO timestamp
#   $4  = projected count
#   $5  = skipped count
#   $6  = removed count
#   $7  = duration seconds
#   $8  = source commit
# ---------------------------------------------------------------------------
append_log() {
    local log_path="$1"
    local status="$2"
    local ts="$3"
    local projected="$4"
    local skipped="$5"
    local removed="$6"
    local duration="$7"
    local commit_sha="$8"

    mkdir -p "$(dirname "${log_path}")"

    # Bootstrap header if file absent or empty
    if [[ ! -s "${log_path}" ]]; then
        cat > "${log_path}" <<'HEADER'
# Swarms Projection Refresh Log

Per-run entries. Last 50 retained (trim older on each append).
HEADER
    fi

    # Append the new entry
    cat >> "${log_path}" <<ENTRY

## ${ts} -- status: ${status}
Projected: ${projected} files
Skipped: ${skipped} files
Removed: ${removed} files
Duration: ${duration}s
Source commit: ${commit_sha}
ENTRY

    # Trim to last 50 entries (each entry starts with "## YYYY-")
    # Count existing ## entries
    local entry_count
    entry_count="$(grep -c '^## [0-9]\{4\}-' "${log_path}" 2>/dev/null || echo 0)"
    if [[ "${entry_count}" -gt 50 ]]; then
        local excess=$(( entry_count - 50 ))
        # Remove the oldest 'excess' entries: each starts at "^## YYYY-" and ends before the next
        local tmp_log
        tmp_log="$(mktemp)"
        awk -v excess="${excess}" '
            /^## [0-9]{4}-/ { entry_num++; if (entry_num <= excess) { skip=1 } else { skip=0 } }
            !skip { print }
        ' "${log_path}" > "${tmp_log}"
        mv "${tmp_log}" "${log_path}"
    fi
}

# ---------------------------------------------------------------------------
# copy_commander_file: copy a commander file into staging with frontmatter
#   $1 = source file
#   $2 = destination file
#   $3 = ISO timestamp
# ---------------------------------------------------------------------------
copy_commander_file() {
    local src="$1"
    local dst="$2"
    local ts="$3"

    if [[ ! -f "${src}" ]]; then
        log_warn "Commander file absent: ${src}"
        return 0
    fi

    mkdir -p "$(dirname "${dst}")"
    inject_frontmatter "${src}" "${dst}" "${ts}" ""
    COUNT_PROJECTED=$(( COUNT_PROJECTED + 1 ))
    log_verbose "PROJECTED COMMANDER  ${src}"
}

# ---------------------------------------------------------------------------
# atomic_swap: rename staging into place
#   $1 = staging path
#   $2 = live projection path
# ---------------------------------------------------------------------------
atomic_swap() {
    local staging="$1"
    local live="$2"
    local old_suffix
    old_suffix=".old.$$.$(date +%s)"
    local old_path="${live}${old_suffix}"

    if [[ -d "${live}" ]]; then
        mv "${live}" "${old_path}"
    fi

    mv "${staging}" "${live}"

    # Remove the old projection (best-effort; not fatal)
    rm -rf "${old_path}" || true
}


# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
    parse_args "$@"

    START_TS="$(iso_now)"
    START_EPOCH="$(epoch_now)"

    log_info "starmynd-andrew-sync.sh -- Swarms projection refresh"
    log_info "Source:      ${SWARMS_HUB}"
    log_info "Destination: ${PROJECTION}"
    if [[ "${DRY_RUN}" -eq 1 ]]; then
        log_info "Mode:        DRY-RUN (no writes)"
    fi

    # Verify source tree exists
    if [[ ! -d "${SWARMS_HUB}" ]]; then
        log_warn "Source swarms tree absent: ${SWARMS_HUB}"
        append_log "${REFRESH_LOG}" "skipped" "${START_TS}" 0 0 0 0 "N/A"
        log_info "Sync complete: no source tree. Status: skipped."
        exit 0
    fi

    if [[ "${DRY_RUN}" -eq 1 ]]; then
        # In dry-run mode: enumerate counts only; no lock, no writes
        local ts
        ts="${START_TS}"
        local bucket
        for bucket in active scoped completed; do
            process_bucket "${SWARMS_HUB}/${bucket}" "${STAGING}/${bucket}" "${ts}"
        done
        # completed-wave-0 fold into scoped
        process_bucket "${SWARMS_HUB}/completed-wave-0" "${STAGING}/scoped" "${ts}" "completed-wave-0"

        local end_epoch
        end_epoch="$(epoch_now)"
        local duration=$(( end_epoch - START_EPOCH ))
        log_info "DRY-RUN complete: would project ${COUNT_PROJECTED} files, ${COUNT_SKIPPED} skipped. Duration: ${duration}s"
        exit 0
    fi

    # Step 1: check lock
    check_lock || exit 1

    # Step 2: acquire lock
    acquire_lock || exit 1

    # Register trap to always release lock on exit
    trap 'release_lock' EXIT

    local ts
    ts="$(iso_now)"
    local commit_sha
    commit_sha="$(get_source_commit)"

    # Step 3: create staging (remove previous debris)
    rm -rf "${STAGING}"
    mkdir -p "${STAGING}"

    # Ensure projection root exists for lock + log persistence
    mkdir -p "${PROJECTION}"

    # Step 4 + 5: enumerate and project all state buckets
    local bucket
    for bucket in active scoped completed; do
        process_bucket "${SWARMS_HUB}/${bucket}" "${STAGING}/${bucket}" "${ts}"
    done

    # completed-wave-0: fold into scoped bucket with state label
    process_bucket "${SWARMS_HUB}/completed-wave-0" "${STAGING}/scoped" "${ts}" "completed-wave-0"

    # Step 6: generate INDEX.md
    generate_index "${STAGING}" "${ts}"

    # Step 7: generate README.md
    generate_readme "${STAGING}/README.md" "${ts}" "${commit_sha}"

    # Step 8: copy commander files
    copy_commander_file "${COMMANDER_DIR}/COMMANDER.md" "${STAGING}/COMMANDER.md" "${ts}"
    copy_commander_file "${COMMANDER_DIR}/ROADMAP.md"   "${STAGING}/ROADMAP.md"   "${ts}"

    # Compute removed count before swap by capturing old slug dirs now,
    # then checking them against the new projection after swap.
    local removed_count=0
    local old_active_slugs=()
    local old_scoped_slugs=()
    local old_completed_slugs=()
    if [[ -d "${PROJECTION}/active" ]]; then
        while IFS= read -r d; do
            old_active_slugs+=("$(basename "${d}")")
        done < <(find "${PROJECTION}/active" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
    fi
    if [[ -d "${PROJECTION}/scoped" ]]; then
        while IFS= read -r d; do
            old_scoped_slugs+=("$(basename "${d}")")
        done < <(find "${PROJECTION}/scoped" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
    fi
    if [[ -d "${PROJECTION}/completed" ]]; then
        while IFS= read -r d; do
            old_completed_slugs+=("$(basename "${d}")")
        done < <(find "${PROJECTION}/completed" -maxdepth 1 -mindepth 1 -type d 2>/dev/null | sort)
    fi

    # Preserve log continuity: carry existing REFRESH-LOG.md into staging before swap
    if [[ -f "${PROJECTION}/REFRESH-LOG.md" ]]; then
        cp "${PROJECTION}/REFRESH-LOG.md" "${STAGING}/REFRESH-LOG.md"
    fi

    # Step 9: atomic swap
    atomic_swap "${STAGING}" "${PROJECTION}"

    # Compute removed count by checking old slugs against new projection
    for slug in "${old_active_slugs[@]+"${old_active_slugs[@]}"}"; do
        if [[ ! -d "${PROJECTION}/active/${slug}" ]]; then
            removed_count=$(( removed_count + 1 ))
        fi
    done
    for slug in "${old_scoped_slugs[@]+"${old_scoped_slugs[@]}"}"; do
        if [[ ! -d "${PROJECTION}/scoped/${slug}" ]]; then
            removed_count=$(( removed_count + 1 ))
        fi
    done
    for slug in "${old_completed_slugs[@]+"${old_completed_slugs[@]}"}"; do
        if [[ ! -d "${PROJECTION}/completed/${slug}" ]]; then
            removed_count=$(( removed_count + 1 ))
        fi
    done
    COUNT_REMOVED="${removed_count}"

    # Step 10: append REFRESH-LOG.md and release lock
    local end_epoch
    end_epoch="$(epoch_now)"
    local duration=$(( end_epoch - START_EPOCH ))

    # REFRESH-LOG.md now lives in the new projection (was in staging, atomically swapped in)
    append_log "${PROJECTION}/REFRESH-LOG.md" "ok" "${ts}" \
        "${COUNT_PROJECTED}" "${COUNT_SKIPPED}" "${COUNT_REMOVED}" "${duration}" "${commit_sha}"

    release_lock
    # Remove trap (already released)
    trap - EXIT

    log_info "Sync complete: ${COUNT_PROJECTED} projected, ${COUNT_SKIPPED} skipped, ${COUNT_REMOVED} removed. Duration: ${duration}s."
}

main "$@"
