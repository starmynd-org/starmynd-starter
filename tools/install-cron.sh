#!/usr/bin/env bash
# install-cron.sh
# SM-054 Wave 2 deliverable.
# Installs (or removes) SM-054 cron entries for the starmynd-andrew operational scripts.
# Idempotent: running twice produces identical crontab output.
# Additive-safe: SM-053 entries (# SM-053 *) are preserved at all times.
#
# Usage:
#   install-cron.sh                  # install (default)
#   install-cron.sh --help
#   install-cron.sh --dry-run        # print planned crontab changes; do NOT write
#   install-cron.sh --uninstall      # remove SM-054 entries only
#   install-cron.sh --show           # print current crontab with SM-054 + SM-053 entries highlighted
#
# Env overrides:
#   ANDREW_ROOT    Override workspace root (default: absolute starmynd-andrew path)
#   TOOLS_DIR      Override tools directory  (default: ANDREW_ROOT/tools)
#   LOGS_CRON_DIR  Override cron log dir     (default: ANDREW_ROOT/logs/cron)

set -euo pipefail

# ---------------------------------------------------------------------------
# Path constants (env-overridable for testing)
# ---------------------------------------------------------------------------
ANDREW_ROOT="${ANDREW_ROOT:-/mnt/c/Users/warne/Documents/life-os/Repos/zz-starmynd-workspaces/starmynd-andrew}"
TOOLS_DIR="${TOOLS_DIR:-${ANDREW_ROOT}/tools}"
LOGS_CRON_DIR="${LOGS_CRON_DIR:-${ANDREW_ROOT}/logs/cron}"

SCRIPT_NAME="$(basename "$0")"

# ---------------------------------------------------------------------------
# Global temp file list for cleanup via EXIT trap (avoids local-var scope issue)
# ---------------------------------------------------------------------------
_TMPFILES=()

cleanup_tmpfiles() {
    local f
    for f in "${_TMPFILES[@]+"${_TMPFILES[@]}"}"; do
        rm -f "${f}"
    done
}

trap 'cleanup_tmpfiles' EXIT

make_tmp() {
    local prefix="${1:-tmp}"
    local tmpf
    tmpf="$(mktemp "/tmp/${prefix}.$$XXXXXX")"
    _TMPFILES+=("${tmpf}")
    echo "${tmpf}"
}

# ---------------------------------------------------------------------------
# CLI state
# ---------------------------------------------------------------------------
MODE="install"   # install | dry-run | uninstall | show

# ---------------------------------------------------------------------------
# parse_args
# ---------------------------------------------------------------------------
parse_args() {
    local arg
    for arg in "$@"; do
        case "${arg}" in
            --help|-h)
                cat <<'EOF'
install-cron.sh

Installs SM-054 cron entries for the starmynd-andrew operational scripts.
SM-053 entries (# SM-053 *) are always preserved.

Usage:
  install-cron.sh                  Install (default): add SM-054 entries idempotently
  install-cron.sh --dry-run        Print planned crontab changes; do NOT write crontab
  install-cron.sh --uninstall      Remove SM-054 entries only; leave everything else
  install-cron.sh --show           Print current crontab with SM-054 + SM-053 entries highlighted
  install-cron.sh --help           Show this message

Env overrides:
  ANDREW_ROOT    Override workspace root
  TOOLS_DIR      Override tools directory
  LOGS_CRON_DIR  Override cron log directory

Cron entries added (SM-054):
  */15 * * * *   starmynd-andrew-dashboard.sh  (every 15 min)
  */30 * * * *   starmynd-andrew-sync.sh        (every 30 min)
  0 */6 * * *    starmynd-andrew-aging.sh        (every 6 hours)

Not on cron (one-shot):
  starmynd-andrew-migrate-sessions.sh

Idempotency: installing twice produces identical crontab output.
EOF
                exit 0
                ;;
            --dry-run)
                MODE="dry-run"
                ;;
            --uninstall)
                MODE="uninstall"
                ;;
            --show)
                MODE="show"
                ;;
            --install)
                MODE="install"
                ;;
            "")
                ;;
            *)
                echo "${SCRIPT_NAME}: unknown argument: ${arg}" >&2
                echo "Run '${SCRIPT_NAME} --help' for usage." >&2
                exit 1
                ;;
        esac
    done
}

# ---------------------------------------------------------------------------
# sm054_entries: emit the 3 cron lines.
# Each line ends with a # SM-054 <name> tag used as the idempotency key.
# ---------------------------------------------------------------------------
sm054_entries() {
    cat <<CRONTAB
*/15 * * * * ${TOOLS_DIR}/starmynd-andrew-dashboard.sh >> ${LOGS_CRON_DIR}/dashboard.log 2>&1   # SM-054 dashboard
*/30 * * * * ${TOOLS_DIR}/starmynd-andrew-sync.sh >> ${LOGS_CRON_DIR}/sync.log 2>&1   # SM-054 sync
0 */6 * * * ${TOOLS_DIR}/starmynd-andrew-aging.sh >> ${LOGS_CRON_DIR}/aging.log 2>&1   # SM-054 aging
CRONTAB
}

# ---------------------------------------------------------------------------
# get_current_crontab: write current crontab to a file; handle "no crontab" gracefully
# ---------------------------------------------------------------------------
get_current_crontab() {
    local outfile="$1"
    # crontab -l exits nonzero and prints "no crontab for <user>" on empty crontab.
    if ! crontab -l > "${outfile}" 2>/dev/null; then
        : > "${outfile}"   # create empty file; empty crontab is valid
    fi
}

# ---------------------------------------------------------------------------
# filter_sm054: strip existing SM-054 entries from a crontab file
# Preserves SM-053 entries and all other entries unchanged.
# Outputs filtered content to stdout.
# ---------------------------------------------------------------------------
filter_sm054() {
    local infile="$1"
    grep -v '# SM-054 ' "${infile}" || true
}

# ---------------------------------------------------------------------------
# highlight_entries: print crontab with SM-054/SM-053 lines colored (tty only)
# ---------------------------------------------------------------------------
highlight_entries() {
    local infile="$1"
    if [[ -t 1 ]]; then
        local green='\033[0;32m'
        local yellow='\033[0;33m'
        local reset='\033[0m'
        while IFS= read -r line; do
            if [[ "${line}" =~ '#'\ SM-054 ]]; then
                printf "${green}%s${reset}\n" "${line}"
            elif [[ "${line}" =~ '#'\ SM-053 ]]; then
                printf "${yellow}%s${reset}\n" "${line}"
            else
                printf '%s\n' "${line}"
            fi
        done < "${infile}"
    else
        cat "${infile}"
    fi
}

# ---------------------------------------------------------------------------
# cmd_show: print current crontab with SM-054 + SM-053 entries highlighted
# ---------------------------------------------------------------------------
cmd_show() {
    local tmpfile
    tmpfile="$(make_tmp crontab.show)"
    get_current_crontab "${tmpfile}"
    if [[ ! -s "${tmpfile}" ]]; then
        echo "(no crontab installed for ${USER})"
        return 0
    fi
    highlight_entries "${tmpfile}"
}

# ---------------------------------------------------------------------------
# cmd_install: idempotent install of SM-054 entries
# dry_run="true" prints diff only; "false" writes crontab.
# ---------------------------------------------------------------------------
cmd_install() {
    local dry_run="${1:-false}"

    local tmpfile_pre tmpfile_new
    tmpfile_pre="$(make_tmp crontab.pre)"
    tmpfile_new="$(make_tmp crontab.new)"

    get_current_crontab "${tmpfile_pre}"

    # Remove existing SM-054 entries (idempotency); keep everything else including SM-053.
    filter_sm054 "${tmpfile_pre}" > "${tmpfile_new}"

    # Ensure file ends with a newline before appending.
    if [[ -s "${tmpfile_new}" ]]; then
        local last_char
        last_char="$(tail -c1 "${tmpfile_new}")"
        if [[ "${last_char}" != "" ]]; then
            echo "" >> "${tmpfile_new}"
        fi
    fi

    # Append SM-054 entries.
    sm054_entries >> "${tmpfile_new}"

    if [[ "${dry_run}" == "true" ]]; then
        echo "--- Planned crontab diff (current -> new) ---"
        echo ""
        echo "SM-054 entries that will be added:"
        sm054_entries
        echo ""
        echo "Existing SM-053 entries preserved (if any):"
        if grep -q '# SM-053 ' "${tmpfile_pre}" 2>/dev/null; then
            grep '# SM-053 ' "${tmpfile_pre}"
        else
            echo "  (none found)"
        fi
        echo ""
        echo "Full resulting crontab (${tmpfile_new}):"
        cat "${tmpfile_new}"
        echo ""
        echo "[dry-run] No changes written to crontab."
        return 0
    fi

    # Create log directory before installing so redirects do not fail.
    mkdir -p "${LOGS_CRON_DIR}"

    # Install the new crontab.
    crontab < "${tmpfile_new}"
    echo "${SCRIPT_NAME}: SM-054 entries installed."
    echo "  dashboard : */15 * * * *"
    echo "  sync      : */30 * * * *"
    echo "  aging     : 0 */6 * * *"
    echo "  log dir   : ${LOGS_CRON_DIR}"
    echo "Run '${SCRIPT_NAME} --show' to verify."
}

# ---------------------------------------------------------------------------
# cmd_uninstall: remove SM-054 entries; preserve all SM-053 + user entries
# ---------------------------------------------------------------------------
cmd_uninstall() {
    local tmpfile_pre tmpfile_new
    tmpfile_pre="$(make_tmp crontab.pre)"
    tmpfile_new="$(make_tmp crontab.new)"

    get_current_crontab "${tmpfile_pre}"

    local before_count after_count removed_count
    before_count="$(grep -c '# SM-054 ' "${tmpfile_pre}" 2>/dev/null || echo 0)"

    filter_sm054 "${tmpfile_pre}" > "${tmpfile_new}"

    after_count="$(grep -c '# SM-054 ' "${tmpfile_new}" 2>/dev/null || echo 0)"
    removed_count=$(( before_count - after_count ))

    if [[ "${removed_count}" -eq 0 ]]; then
        echo "${SCRIPT_NAME}: no SM-054 entries found; crontab unchanged."
        return 0
    fi

    crontab < "${tmpfile_new}"
    echo "${SCRIPT_NAME}: removed ${removed_count} SM-054 entry/entries."
    echo "SM-053 entries and user entries preserved."
    echo "Run '${SCRIPT_NAME} --show' to verify."
}

# ---------------------------------------------------------------------------
# main
# ---------------------------------------------------------------------------
main() {
    parse_args "$@"

    case "${MODE}" in
        install)
            cmd_install "false"
            ;;
        dry-run)
            cmd_install "true"
            ;;
        uninstall)
            cmd_uninstall
            ;;
        show)
            cmd_show
            ;;
    esac
}

main "$@"
