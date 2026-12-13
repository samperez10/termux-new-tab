#!/data/data/com.termux/files/usr/bin/env bash
set -euo pipefail

RAW_URL="https://raw.githubusercontent.com/samperez10/termux-new-tab/${TERMUX_NEW_TAB_BRANCH:-main}/termux"
ACTION="install"
TMP_FILE=""

cleanup() {
    [[ -n "$TMP_FILE" && -f "$TMP_FILE" ]] && rm -f -- "$TMP_FILE"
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

TARGET="${PREFIX}/bin/termux"

if [[ "$ACTION" == "uninstall" ]]; then
    if [[ -e "$TARGET" || -L "$TARGET" ]]; then
        rm -f -- "$TARGET"
        printf 'Removed %s\n' "$TARGET"
    else
        printf 'Nothing to remove at %s\n' "$TARGET"
    fi
    exit 0
fi

SCRIPT_PATH="${BASH_SOURCE[0]:-}"
LOCAL_SOURCE=""
if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" && pwd)"
    [[ -f "${SCRIPT_DIR}/termux" ]] && LOCAL_SOURCE="${SCRIPT_DIR}/termux"
fi

if [[ -n "$LOCAL_SOURCE" ]]; then
    cp -f -- "$LOCAL_SOURCE" "$TARGET"
else
    TMP_FILE="$(mktemp "${TMPDIR:-${PREFIX}/tmp}/termux-new-tab.XXXXXX")"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$RAW_URL" -o "$TMP_FILE" || die "failed to download ${RAW_URL}"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$TMP_FILE" "$RAW_URL" || die "failed to download ${RAW_URL}"
    else
        die "neither 'curl' nor 'wget' is installed (run: pkg install curl)."
    fi
    [[ -s "$TMP_FILE" ]] && head -n 1 "$TMP_FILE" | grep -q '^#!' || die "downloaded script is invalid."
    cp -f -- "$TMP_FILE" "$TARGET"
fi

chmod 0755 -- "$TARGET"
printf 'Installed %s\nTry it now: termux new-tab\n' "$TARGET"
