#!/usr/bin/env bash
# starmynd-andrew-migrate-sessions.sh
# One-shot evacuation of life-os/Sessions/ per SESSION-ARCHIVE-POLICY.md Option B split.
# Usage:
#   ./starmynd-andrew-migrate-sessions.sh           (dry-run; default)
#   ./starmynd-andrew-migrate-sessions.sh --dry-run
#   ./starmynd-andrew-migrate-sessions.sh --commit
#   ./starmynd-andrew-migrate-sessions.sh --commit-removal
#   ./starmynd-andrew-migrate-sessions.sh --help

set -euo pipefail

# Absolute path roots
SESSIONS_ROOT="/mnt/c/Users/warne/Documents/life-os/Sessions"
SWARMS_ROOT="/mnt/c/Users/warne/Documents/life-os/Repos/swarms/swarms"
ANDREW_ROOT="/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew"
LOGS_SESSIONS_ROOT="${ANDREW_ROOT}/logs/sessions"

# Migration execution date for age calculations
MIGRATION_DATE="$(date +%F)"

# ---------------------------------------------------------------------------
# parse_args: set MODE from argv
# ---------------------------------------------------------------------------
parse_args() {
    local mode="dry-run"
    local arg
    for arg in "$@"; do
        case "${arg}" in
            --help|-h)
                cat <<'EOF'
starmynd-andrew-migrate-sessions.sh

Evacuates life-os/Sessions/ to starmynd-andrew/logs/sessions/ and
Repos/swarms/swarms/<state>/<swarm>/sessions/ per SESSION-ARCHIVE-POLICY.md.

Modes:
  (no flag)        Dry-run: prints planned moves, writes MIGRATION-REPORT.md, moves nothing.
  --dry-run        Same as no flag.
  --commit         Copies files to destinations, verifies byte counts, leaves sources intact.
  --commit-removal Runs --commit, then prompts for confirmation before removing sources.

Confirmation for --commit-removal:
  If stdin is a tty: interactive prompt (type MIGRATE to proceed).
  Otherwise:         set SM054_CONFIRM_REMOVAL=yes in the environment.

Idempotent: running a second time on already-migrated files is a no-op.
EOF
                exit 0
                ;;
            --dry-run)
                mode="dry-run"
                ;;
            --commit)
                mode="commit"
                ;;
            --commit-removal)
                mode="commit-removal"
                ;;
            *)
                echo "Unknown argument: ${arg}. Use --help for usage." >&2
                exit 1
                ;;
        esac
    done
    echo "${mode}"
}

# ---------------------------------------------------------------------------
# scan_slugs_in_file: emit one normalized slug per line from a file's
# first 100 lines + frontmatter. Recognizes: SC SM SYS VO SEC DES VSR PKM BL JS
# ---------------------------------------------------------------------------
scan_slugs_in_file() {
    local filepath="${1}"
    local head_content
    head_content="$(head -n 100 "${filepath}" 2>/dev/null || true)"

    # grep all slug patterns; normalize to uppercase with hyphen-padded 3-digit number
    echo "${head_content}" \
        | grep -oiE '\b(sc|sm|sys|vo|sec|des|vsr|pkm|bl|js)-[0-9]+\b' \
        | tr '[:lower:]' '[:upper:]' \
        | sed -E 's/^([A-Z]+)-0*([0-9]+)$/\1-\2/' \
        | awk -F'-' '{ printf "%s-%03d\n", $1, $2 }' \
        | sort -u
}

# ---------------------------------------------------------------------------
# extract_slug_from_filename: extract the first slug encoded in the basename.
# Handles: 2026-04-23_sc040-topic.md or 2026-04-23_sm-052-topic.md
# ---------------------------------------------------------------------------
extract_slug_from_filename() {
    local basename="${1}"
    local slug
    # Match prefix-style slugs in the topic portion (after the date and underscore)
    slug="$(echo "${basename}" \
        | grep -oiE '(sc|sm|sys|vo|sec|des|vsr|pkm|bl|js)-?[0-9]+' \
        | head -1 \
        | tr '[:lower:]' '[:upper:]' \
        | sed -E 's/^([A-Z]+)-?0*([0-9]+)$/\1-\2/' \
        | awk -F'-' '{ printf "%s-%03d\n", $1, $2 }')" \
        || true
    echo "${slug}"
}

# ---------------------------------------------------------------------------
# find_swarm_folder: search all state buckets for a folder matching slug.
# Prints one result per line; caller decides on 0/1/many.
# ---------------------------------------------------------------------------
find_swarm_folder() {
    local slug="${1}"
    local slug_lower
    slug_lower="$(echo "${slug}" | tr '[:upper:]' '[:lower:]')"
    # Remove hyphen between prefix and number for directory-style matching (sc-040 -> sc040 also)
    local slug_compact
    slug_compact="$(echo "${slug_lower}" | sed 's/-//')"

    find "${SWARMS_ROOT}" -maxdepth 2 -type d \
        \( -iname "*-${slug_lower}-*" -o -iname "*-${slug_compact}-*" \) \
        2>/dev/null \
        | sort
}

# ---------------------------------------------------------------------------
# days_between: compute (date_b - date_a) in days.
# Both args are YYYY-MM-DD. Returns a non-negative integer via stdout.
# ---------------------------------------------------------------------------
days_between() {
    local date_a="${1}"
    local date_b="${2}"
    local epoch_a epoch_b
    epoch_a="$(date -d "${date_a}" +%s 2>/dev/null || date -j -f '%Y-%m-%d' "${date_a}" +%s)"
    epoch_b="$(date -d "${date_b}" +%s 2>/dev/null || date -j -f '%Y-%m-%d' "${date_b}" +%s)"
    echo $(( (epoch_b - epoch_a) / 86400 ))
}

# ---------------------------------------------------------------------------
# compute_destination: apply the 5-step rule; echoes dest_path|classification|notes
# classification: swarm-tied | general | archived | multi-swarm | edge-case
# ---------------------------------------------------------------------------
compute_destination() {
    local filepath="${1}"
    local basename
    basename="$(basename "${filepath}")"

    # Filename must match YYYY-MM-DD_topic.md
    if ! echo "${basename}" | grep -qE '^[0-9]{4}-[0-9]{2}-[0-9]{2}_[^/]+\.md$'; then
        echo "SKIP||edge-case|non-standard filename or missing date prefix"
        return
    fi

    local file_date="${basename:0:10}"
    local yyyy_mm="${basename:0:7}"
    local yyyy="${basename:0:4}"

    # Step 1+2: gather slugs. Prefer filename slug as primary.
    local filename_slug
    filename_slug="$(extract_slug_from_filename "${basename}")"

    local body_slugs
    body_slugs="$(scan_slugs_in_file "${filepath}")"

    # If no slugs anywhere: general routing
    if [[ -z "${filename_slug}" && -z "${body_slugs}" ]]; then
        local age_days
        age_days="$(days_between "${file_date}" "${MIGRATION_DATE}")"
        if [[ "${age_days}" -ge 180 ]]; then
            echo "${LOGS_SESSIONS_ROOT}/archive/${yyyy}/${basename}|archived|no slug; age ${age_days}d >= 180"
        else
            echo "${LOGS_SESSIONS_ROOT}/${yyyy_mm}/${basename}|general|no slug found"
        fi
        return
    fi

    # Step 3: determine primary slug
    local primary_slug
    if [[ -n "${filename_slug}" ]]; then
        primary_slug="${filename_slug}"
    else
        # Most frequent in body; scan_slugs_in_file already returns sorted unique;
        # re-scan without -u to pick by frequency
        primary_slug="$(head -n 100 "${filepath}" 2>/dev/null \
            | grep -oiE '\b(sc|sm|sys|vo|sec|des|vsr|pkm|bl|js)-[0-9]+\b' \
            | tr '[:lower:]' '[:upper:]' \
            | sed -E 's/^([A-Z]+)-0*([0-9]+)$/\1-\2/' \
            | awk -F'-' '{ printf "%s-%03d\n", $1, $2 }' \
            | sort | uniq -c | sort -rn | awk '{print $2}' | head -1)"
    fi

    if [[ -z "${primary_slug}" ]]; then
        # Fallback: use first body slug
        primary_slug="$(echo "${body_slugs}" | head -1)"
    fi

    if [[ -z "${primary_slug}" ]]; then
        echo "SKIP||edge-case|slug extraction failed unexpectedly"
        return
    fi

    # Find swarm folder(s)
    local matches
    matches="$(find_swarm_folder "${primary_slug}")"

    if [[ -z "${matches}" ]]; then
        # No folder found; fall through to general
        local age_days
        age_days="$(days_between "${file_date}" "${MIGRATION_DATE}")"
        if [[ "${age_days}" -ge 180 ]]; then
            echo "${LOGS_SESSIONS_ROOT}/archive/${yyyy}/${basename}|archived|slug ${primary_slug} no folder; age ${age_days}d >= 180"
        else
            echo "${LOGS_SESSIONS_ROOT}/${yyyy_mm}/${basename}|no-match|slug ${primary_slug} found but no swarm folder"
        fi
        return
    fi

    local match_count
    match_count="$(echo "${matches}" | wc -l)"

    local primary_folder
    primary_folder="$(echo "${matches}" | head -1)"

    if [[ "${match_count}" -eq 1 ]]; then
        echo "${primary_folder}/sessions/${basename}|swarm-tied|${primary_slug}"
    else
        # Multi-swarm: primary goes to first folder; pointers in the rest
        local secondary_folders
        secondary_folders="$(echo "${matches}" | tail -n +2)"
        echo "${primary_folder}/sessions/${basename}|multi-swarm|${primary_slug}; pointers in: $(echo "${secondary_folders}" | tr '\n' ' ')"
    fi
}

# ---------------------------------------------------------------------------
# do_copy: mkdir -p destination dir, cp source to dest. Skip if dest exists
# and byte counts match (idempotent). Return: "copied", "skipped", or "conflict".
# ---------------------------------------------------------------------------
do_copy() {
    local src="${1}"
    local dest="${2}"
    local dest_dir
    dest_dir="$(dirname "${dest}")"

    mkdir -p "${dest_dir}"

    if [[ -f "${dest}" ]]; then
        local src_size dest_size
        src_size="$(wc -c < "${src}")"
        dest_size="$(wc -c < "${dest}")"
        if [[ "${src_size}" -eq "${dest_size}" ]]; then
            echo "skipped"
            return
        else
            echo "conflict"
            return
        fi
    fi

    cp "${src}" "${dest}"
    echo "copied"
}

# ---------------------------------------------------------------------------
# do_verify: confirm dest file exists and byte count matches source.
# Echoes "ok" or "fail:<detail>"
# ---------------------------------------------------------------------------
do_verify() {
    local src="${1}"
    local dest="${2}"
    if [[ ! -f "${dest}" ]]; then
        echo "fail:dest missing"
        return
    fi
    local src_size dest_size
    src_size="$(wc -c < "${src}")"
    dest_size="$(wc -c < "${dest}")"
    if [[ "${src_size}" -eq "${dest_size}" ]]; then
        echo "ok"
    else
        echo "fail:size mismatch src=${src_size} dest=${dest_size}"
    fi
}

# ---------------------------------------------------------------------------
# do_remove: remove source file. Only called after do_verify returned "ok".
# ---------------------------------------------------------------------------
do_remove() {
    local src="${1}"
    rm -f "${src}"
}

# ---------------------------------------------------------------------------
# write_report: write MIGRATION-REPORT.md from collected data arrays.
# Args: mode, all data passed via global arrays.
# ---------------------------------------------------------------------------
write_report() {
    local mode="${1}"
    local generated_at
    generated_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    local report_path="${LOGS_SESSIONS_ROOT}/MIGRATION-REPORT.md"

    mkdir -p "${LOGS_SESSIONS_ROOT}"

    cat > "${report_path}" <<EOF
---
title: "Session Migration Report"
generated_at: "${generated_at}"
mode: "${mode}"
source_count: ${STAT_SOURCE}
swarm_tied_count: ${STAT_SWARM_TIED}
general_count: ${STAT_GENERAL}
archived_count: ${STAT_ARCHIVED}
multi_swarm_count: ${STAT_MULTI_SWARM}
no_match_count: ${STAT_NO_MATCH}
edge_case_count: ${STAT_EDGE_CASE}
---

# Session Migration Report

Run at: ${generated_at}
Mode: ${mode}

## Counts

- Source files discovered: ${STAT_SOURCE}
- Swarm-tied: ${STAT_SWARM_TIED}
- General (active): ${STAT_GENERAL}
- General (archive, >180d): ${STAT_ARCHIVED}
- Multi-swarm (pointer stubs created): ${STAT_MULTI_SWARM}
- Slug matched but no folder (fell through to general): ${STAT_NO_MATCH}
- Edge case (non-standard filename or no date): ${STAT_EDGE_CASE}

## Full mapping table

| # | Source | Destination | Classification | Notes |
|---|--------|-------------|----------------|-------|
EOF

    local i
    for i in "${!REPORT_SOURCES[@]}"; do
        local row_num=$(( i + 1 ))
        local src_short dest_short
        src_short="${REPORT_SOURCES[$i]#"${SESSIONS_ROOT}/"}"
        if [[ "${REPORT_DESTS[$i]}" == "SKIP" ]]; then
            dest_short="(skipped)"
        else
            dest_short="${REPORT_DESTS[$i]#/mnt/c/Users/warne/Documents/life-os/}"
        fi
        printf '| %d | %s | %s | %s | %s |\n' \
            "${row_num}" \
            "${src_short}" \
            "${dest_short}" \
            "${REPORT_CLASSES[$i]}" \
            "${REPORT_NOTES[$i]}" >> "${report_path}"
    done

    cat >> "${report_path}" <<EOF

## Edge case detail

EOF

    local found_edge=0
    for i in "${!REPORT_SOURCES[@]}"; do
        if [[ "${REPORT_CLASSES[$i]}" == "edge-case" ]]; then
            found_edge=1
            echo "**${REPORT_SOURCES[$i]#"${SESSIONS_ROOT}/"}**: ${REPORT_NOTES[$i]}" >> "${report_path}"
            echo "" >> "${report_path}"
        fi
    done

    if [[ "${found_edge}" -eq 0 ]]; then
        echo "No edge cases detected." >> "${report_path}"
    fi

    echo "${report_path}"
}

# ---------------------------------------------------------------------------
# create_pointer_stub: write a .pointer.md in a secondary swarm folder
# ---------------------------------------------------------------------------
create_pointer_stub() {
    local primary_dest="${1}"
    local secondary_folder="${2}"
    local basename
    basename="$(basename "${primary_dest}")"
    local pointer_dir="${secondary_folder}/sessions"
    local pointer_path="${pointer_dir}/${basename}.pointer.md"

    mkdir -p "${pointer_dir}"

    if [[ ! -f "${pointer_path}" ]]; then
        cat > "${pointer_path}" <<EOF
# Pointer
This session is archived at: ${primary_dest}
It references this swarm but was assigned to the primary swarm by the Option B split rule.
EOF
    fi
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
    local mode
    mode="$(parse_args "$@")"

    # Collect all session .md files
    local all_files=()
    if [[ -d "${SESSIONS_ROOT}" ]]; then
        while IFS= read -r -d '' f; do
            all_files+=("${f}")
        done < <(find "${SESSIONS_ROOT}" -type f -name "*.md" -print0 | sort -z)
    fi

    # Also collect non-.md files in Sessions/ for edge-case reporting
    local non_md_files=()
    if [[ -d "${SESSIONS_ROOT}" ]]; then
        while IFS= read -r -d '' f; do
            non_md_files+=("${f}")
        done < <(find "${SESSIONS_ROOT}" -type f ! -name "*.md" -print0 2>/dev/null | sort -z)
    fi

    # Counters
    STAT_SOURCE=0
    STAT_SWARM_TIED=0
    STAT_GENERAL=0
    STAT_ARCHIVED=0
    STAT_MULTI_SWARM=0
    STAT_NO_MATCH=0
    STAT_EDGE_CASE=0

    # Report arrays
    REPORT_SOURCES=()
    REPORT_DESTS=()
    REPORT_CLASSES=()
    REPORT_NOTES=()

    # Add non-.md files as edge cases
    local nf
    for nf in "${non_md_files[@]+"${non_md_files[@]}"}"; do
        (( STAT_EDGE_CASE++ )) || true
        REPORT_SOURCES+=("${nf}")
        REPORT_DESTS+=("SKIP")
        REPORT_CLASSES+=("edge-case")
        REPORT_NOTES+=("not a .md file; skipped")
    done

    # Process each .md file
    local filepath
    for filepath in "${all_files[@]+"${all_files[@]}"}"; do
        (( STAT_SOURCE++ )) || true

        local result dest classification notes
        result="$(compute_destination "${filepath}")"
        dest="$(echo "${result}" | cut -d'|' -f1)"
        classification="$(echo "${result}" | cut -d'|' -f2)"
        notes="$(echo "${result}" | cut -d'|' -f3-)"

        REPORT_SOURCES+=("${filepath}")
        REPORT_DESTS+=("${dest}")
        REPORT_CLASSES+=("${classification}")
        REPORT_NOTES+=("${notes}")

        case "${classification}" in
            swarm-tied)
                (( STAT_SWARM_TIED++ )) || true
                ;;
            multi-swarm)
                (( STAT_SWARM_TIED++ )) || true
                (( STAT_MULTI_SWARM++ )) || true
                ;;
            general)
                (( STAT_GENERAL++ )) || true
                ;;
            archived)
                (( STAT_ARCHIVED++ )) || true
                ;;
            no-match)
                (( STAT_NO_MATCH++ )) || true
                (( STAT_GENERAL++ )) || true
                ;;
            edge-case)
                (( STAT_EDGE_CASE++ )) || true
                ;;
        esac
    done

    # Print plan in all modes
    echo "Mode: ${mode}"
    echo "Source files: ${STAT_SOURCE}"
    echo ""
    echo "Classification summary:"
    echo "  Swarm-tied:               ${STAT_SWARM_TIED}"
    echo "  Multi-swarm (with stubs): ${STAT_MULTI_SWARM}"
    echo "  General (active):         ${STAT_GENERAL}"
    echo "  General (archived >180d): ${STAT_ARCHIVED}"
    echo "  Slug no folder found:     ${STAT_NO_MATCH}"
    echo "  Edge cases (skipped):     ${STAT_EDGE_CASE}"
    echo ""

    if [[ "${mode}" == "dry-run" ]]; then
        echo "DRY RUN: no files moved. Planned destinations:"
        echo ""
        local i src_short dest_short
        for i in "${!REPORT_SOURCES[@]}"; do
            src_short="${REPORT_SOURCES[$i]#"${SESSIONS_ROOT}/"}"
            echo "  [${REPORT_CLASSES[$i]}] ${src_short}"
            if [[ "${REPORT_DESTS[$i]}" != "SKIP" ]]; then
                dest_short="${REPORT_DESTS[$i]#/mnt/c/Users/warne/Documents/life-os/}"
                echo "    -> ${dest_short}"
            else
                echo "    -> (skipped: ${REPORT_NOTES[$i]})"
            fi
        done
        echo ""
    fi

    # Write report for all modes
    local report_path
    report_path="$(write_report "${mode}")"
    echo "Report written: ${report_path}"

    if [[ "${mode}" == "dry-run" ]]; then
        return 0
    fi

    # commit and commit-removal: copy files
    local copy_count=0
    local skip_count=0
    local conflict_count=0
    local conflict_files=()
    local copied_pairs=()  # "src::dest" for later verification

    local i
    for i in "${!REPORT_SOURCES[@]}"; do
        local src="${REPORT_SOURCES[$i]}"
        local dest="${REPORT_DESTS[$i]}"
        local class="${REPORT_CLASSES[$i]}"

        if [[ "${dest}" == "SKIP" || "${class}" == "edge-case" ]]; then
            continue
        fi

        local copy_result
        copy_result="$(do_copy "${src}" "${dest}")"

        case "${copy_result}" in
            copied)
                (( copy_count++ )) || true
                copied_pairs+=("${src}::${dest}")

                # Handle pointer stubs for multi-swarm
                if [[ "${class}" == "multi-swarm" ]]; then
                    local notes="${REPORT_NOTES[$i]}"
                    local pointers_section="${notes#*pointers in: }"
                    local pf
                    for pf in ${pointers_section}; do
                        create_pointer_stub "${dest}" "${pf}"
                    done
                fi
                ;;
            skipped)
                (( skip_count++ )) || true
                ;;
            conflict)
                (( conflict_count++ )) || true
                conflict_files+=("${src}")
                ;;
        esac
    done

    echo "Copied: ${copy_count} | Skipped (already at dest): ${skip_count} | Conflicts: ${conflict_count}"

    if [[ "${conflict_count}" -gt 0 ]]; then
        echo "CONFLICTS (dest exists with different size; not overwritten):"
        local cf
        for cf in "${conflict_files[@]+"${conflict_files[@]}"}"; do
            echo "  ${cf}"
        done
    fi

    # Verify all copied files
    local verify_ok=0
    local verify_fail=0
    local failed_pairs=()

    local pair v_src v_dest vr
    for pair in "${copied_pairs[@]+"${copied_pairs[@]}"}"; do
        v_src="${pair%%::*}"
        v_dest="${pair##*::}"
        vr="$(do_verify "${v_src}" "${v_dest}")"
        if [[ "${vr}" == "ok" ]]; then
            (( verify_ok++ )) || true
        else
            (( verify_fail++ )) || true
            failed_pairs+=("${v_src} -> ${vr}")
        fi
    done

    echo "Verification: ${verify_ok} ok | ${verify_fail} failed"

    if [[ "${verify_fail}" -gt 0 ]]; then
        echo "VERIFICATION FAILURES:"
        local fp
        for fp in "${failed_pairs[@]+"${failed_pairs[@]}"}"; do
            echo "  ${fp}"
        done
        echo "Aborting: do not remove sources when verification has failures." >&2
        return 1
    fi

    if [[ "${mode}" == "commit" ]]; then
        echo "Commit complete. Sources preserved. Run --commit-removal to remove sources after reviewing the report."
        return 0
    fi

    # commit-removal: confirm then remove
    local confirmed=0
    if [[ -t 0 ]]; then
        printf 'About to remove %d source files from %s.\n' "${copy_count}" "${SESSIONS_ROOT}"
        printf 'Type MIGRATE to proceed (anything else aborts): '
        local answer
        read -r answer
        if [[ "${answer}" == "MIGRATE" ]]; then
            confirmed=1
        fi
    else
        if [[ "${SM054_CONFIRM_REMOVAL:-}" == "yes" ]]; then
            confirmed=1
        fi
    fi

    if [[ "${confirmed}" -ne 1 ]]; then
        echo "Removal not confirmed. Sources preserved."
        return 0
    fi

    local removed=0 r_src
    for pair in "${copied_pairs[@]+"${copied_pairs[@]}"}"; do
        r_src="${pair%%::*}"
        do_remove "${r_src}"
        (( removed++ )) || true
    done

    echo "Removed ${removed} source files."
    return 0
}

# Global report arrays (must be in global scope for write_report to access)
declare -a REPORT_SOURCES=()
declare -a REPORT_DESTS=()
declare -a REPORT_CLASSES=()
declare -a REPORT_NOTES=()
STAT_SOURCE=0
STAT_SWARM_TIED=0
STAT_GENERAL=0
STAT_ARCHIVED=0
STAT_MULTI_SWARM=0
STAT_NO_MATCH=0
STAT_EDGE_CASE=0

main "$@"
