#!/data/data/com.termux/files/usr/bin/env bash
set -euo pipefail

BASE_URL="https://raw.githubusercontent.com/samperez10/termux-new-tab/${TERMUX_NEW_TAB_BRANCH:-main}"
ACTION="install"
TMP_DIR=""

cleanup() {
    if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
        rm -rf -- "$TMP_DIR"
    fi
}
trap cleanup EXIT

die() {
    printf 'install.sh: error: %s\n' "$*" >&2
    exit 1
}

require_termux() {
    if [[ -z "${TERMUX_VERSION:-}" && "${PREFIX:-}" != *"/com.termux"* ]]; then
        die "this installer only works inside Termux on Android."
    fi
    if [[ -z "${PREFIX:-}" || ! -d "${PREFIX}/bin" ]]; then
        die "Termux \$PREFIX/bin not found (must be run inside native Termux)."
    fi
    command -v am >/dev/null 2>&1 || die "Termux 'am' command not found (run: pkg install termux-am)."
}

download_file() {
    local url="$1" dest="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest" || die "failed to download ${url}"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url" || die "failed to download ${url}"
    else
        die "neither 'curl' nor 'wget' is installed (run: pkg install curl)."
    fi
    [[ -s "$dest" ]] || die "downloaded file from ${url} is empty."
}

strip_props_block() {
    local props_file="$1"
    [[ -f "$props_file" ]] || return 0
    grep -q '^# >>> termux-new-tab >>>$' "$props_file" || return 0
    local tmp_props
    tmp_props="$(mktemp "${TMPDIR:-${PREFIX}/tmp}/termux-props.XXXXXX")"
    awk '
        /^# >>> termux-new-tab >>>$/ { skip = 1; next }
        /^# <<< termux-new-tab <<<$/ { skip = 0; next }
        !skip { print }
    ' "$props_file" > "$tmp_props"
    mv -f -- "$tmp_props" "$props_file"
}

apply_termux_properties() {
    local props_dir="${HOME}/.termux"
    local props_file="${props_dir}/termux.properties"
    mkdir -p -- "$props_dir"
    [[ -f "$props_file" ]] || : > "$props_file"

    # Remove any previous managed block so re-running install.sh is idempotent
    strip_props_block "$props_file"

    local -a entries=()
    if ! grep -qE '^[[:space:]]*terminal-transcript-rows[[:space:]]*=' "$props_file"; then
        entries+=("terminal-transcript-rows = 1000")
    fi
    if ! grep -qE '^[[:space:]]*delete-tmpdir-files-older-than-x-days-on-exit[[:space:]]*=' "$props_file"; then
        entries+=("delete-tmpdir-files-older-than-x-days-on-exit = 1")
    fi

    if ((${#entries[@]} > 0)); then
        {
            if [[ -s "$props_file" && -n "$(tail -n 1 "$props_file")" ]]; then
                printf '\n'
            fi
            printf '# >>> termux-new-tab >>>\n'
            printf '%s\n' "${entries[@]}"
            printf '# <<< termux-new-tab <<<\n'
        } >> "$props_file"
    fi

    if command -v termux-reload-settings >/dev/null 2>&1; then
        termux-reload-settings 2>/dev/null || true
    fi
}

case "${1:-}" in
    "") ;;
    --uninstall) ACTION="uninstall" ;;
    -h|--help)
        cat <<'EOF'
Usage:
  curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
  curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash -s -- --uninstall
EOF
        exit 0
        ;;
    *) die "unknown option '$1' (use --uninstall or --help)" ;;
esac

require_termux

TARGET_BIN="${PREFIX}/bin/termux"
TARGET_HOOK="${PREFIX}/etc/profile.d/termux-new-tab.sh"
PROPS_FILE="${HOME}/.termux/termux.properties"
CACHE_DIR="${HOME}/.cache/termux-new-tab"

if [[ "$ACTION" == "uninstall" ]]; then
    [[ -e "$TARGET_BIN" || -L "$TARGET_BIN" ]] && { rm -f -- "$TARGET_BIN"; printf 'Removed %s\n' "$TARGET_BIN"; }
    [[ -e "$TARGET_HOOK" || -L "$TARGET_HOOK" ]] && { rm -f -- "$TARGET_HOOK"; printf 'Removed %s\n' "$TARGET_HOOK"; }
    if [[ -f "$PROPS_FILE" ]] && grep -q '^# >>> termux-new-tab >>>$' "$PROPS_FILE"; then
        strip_props_block "$PROPS_FILE"
        printf 'Reverted %s\n' "$PROPS_FILE"
        command -v termux-reload-settings >/dev/null 2>&1 && termux-reload-settings 2>/dev/null || true
    fi
    [[ -d "$CACHE_DIR" ]] && rm -rf -- "$CACHE_DIR"
    printf 'Uninstalled termux-new-tab and restored Termux defaults.\n'
    exit 0
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
LOCAL_DIR=""
if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    CANDIDATE="$(cd -- "$(dirname -- "$SCRIPT_PATH")" && pwd)"
    if [[ -f "${CANDIDATE}/termux" && -f "${CANDIDATE}/termux-new-tab-profile.sh" ]]; then
        LOCAL_DIR="$CANDIDATE"
    fi
fi

mkdir -p -- "${PREFIX}/etc/profile.d"

if [[ -n "$LOCAL_DIR" ]]; then
    cp -f -- "${LOCAL_DIR}/termux" "$TARGET_BIN"
    cp -f -- "${LOCAL_DIR}/termux-new-tab-profile.sh" "$TARGET_HOOK"
else
    TMP_DIR="$(mktemp -d "${TMPDIR:-${PREFIX}/tmp}/termux-new-tab.XXXXXX")"
    download_file "${BASE_URL}/termux" "${TMP_DIR}/termux"
    head -n 1 "${TMP_DIR}/termux" | grep -q '^#!' || die "downloaded 'termux' script is invalid."
    download_file "${BASE_URL}/termux-new-tab-profile.sh" "${TMP_DIR}/termux-new-tab-profile.sh"
    cp -f -- "${TMP_DIR}/termux" "$TARGET_BIN"
    cp -f -- "${TMP_DIR}/termux-new-tab-profile.sh" "$TARGET_HOOK"
fi

chmod 0755 -- "$TARGET_BIN"
chmod 0644 -- "$TARGET_HOOK"
apply_termux_properties

cat <<EOF
Installed:
  - ${TARGET_BIN}
  - ${TARGET_HOOK} (per-tab RAM optimization + auto-recovery for all tabs)
  - ${PROPS_FILE} (terminal-transcript-rows = 1000, auto tmp cleanup)

Try it now:  termux new-tab
Revert opts: termux reset

Tip (Android 12+): To stop Android from killing tabs with signal 9:
  1. Settings -> Apps -> Termux -> Battery -> Unrestricted
  2. Settings -> Developer options -> Disable child process restrictions -> ON
EOF
