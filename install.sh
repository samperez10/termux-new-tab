#!/data/data/com.termux/files/usr/bin/env bash
set -euo pipefail

REPO_OWNER="samperez10"
REPO_NAME="termux-new-tab"
BRANCH="${TERMUX_NEW_TAB_BRANCH:-main}"
RAW_URL="https://raw.githubusercontent.com/${REPO_OWNER}/${REPO_NAME}/${BRANCH}/termux"

MODE="copy"
ACTION="install"
CUSTOM_PREFIX=""
TMP_FILE=""

cleanup() {
    if [[ -n "$TMP_FILE" && -f "$TMP_FILE" ]]; then
        rm -f -- "$TMP_FILE"
    fi
}
trap cleanup EXIT

usage() {
    cat <<'EOF'
Usage:
  # One-line install (inside Termux)
  curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash

  # Local install
  ./install.sh [options]

Options:
  --prefix <dir>   Install directory (default: $PREFIX/bin)
  --link           Install as a symlink instead of copying (local clone only)
  --uninstall      Remove the installed 'termux' command
  -h, --help       Show this help message
EOF
}

die() {
    printf 'install.sh: error: %s\n' "$*" >&2
    exit 1
}

require_termux() {
    if [[ -z "${TERMUX_VERSION:-}" && "${PREFIX:-}" != *"/com.termux"* ]]; then
        die "this installer only works inside Termux on Android."
    fi
    if [[ -z "${PREFIX:-}" || ! -d "${PREFIX}/bin" ]]; then
        die "Termux \$PREFIX/bin not found (must be run inside native Termux, not a Linux container)."
    fi
    command -v am >/dev/null 2>&1 || die "Termux 'am' command not found (install it with: pkg install termux-am)."
}

download_script() {
    local dest="$1"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$RAW_URL" -o "$dest" || die "failed to download ${RAW_URL}"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$RAW_URL" || die "failed to download ${RAW_URL}"
    else
        die "neither 'curl' nor 'wget' is installed (install curl with: pkg install curl)."
    fi

    if [[ ! -s "$dest" ]] || ! head -n 1 "$dest" | grep -q '^#!'; then
        die "downloaded file from ${RAW_URL} does not look like a valid script."
    fi
}

while (($# > 0)); do
    case "$1" in
        --prefix)
            (($# >= 2)) || die "--prefix requires a directory path"
            CUSTOM_PREFIX="$2"
            shift 2
            ;;
        --prefix=*)
            CUSTOM_PREFIX="${1#*=}"
            shift
            ;;
        --link)
            MODE="link"
            shift
            ;;
        --uninstall)
            ACTION="uninstall"
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option '$1'"
            ;;
    esac
done

require_termux

INSTALL_DIR="${CUSTOM_PREFIX:-${PREFIX}/bin}"
TARGET="${INSTALL_DIR}/termux"

if [[ "$ACTION" == "uninstall" ]]; then
    if [[ -e "$TARGET" || -L "$TARGET" ]]; then
        rm -f -- "$TARGET"
        printf 'Removed %s\n' "$TARGET"
    else
        printf 'Nothing to remove at %s\n' "$TARGET"
    fi
    exit 0
fi

# Detect whether we're running from a local git clone or piped via `curl | bash`
SCRIPT_PATH="${BASH_SOURCE[0]:-}"
LOCAL_SOURCE=""
if [[ -n "$SCRIPT_PATH" && -f "$SCRIPT_PATH" ]]; then
    SCRIPT_DIR="$(cd -- "$(dirname -- "$SCRIPT_PATH")" && pwd)"
    if [[ -f "${SCRIPT_DIR}/termux" ]]; then
        LOCAL_SOURCE="${SCRIPT_DIR}/termux"
    fi
fi

mkdir -p -- "$INSTALL_DIR"

if [[ -n "$LOCAL_SOURCE" ]]; then
    chmod 0755 -- "$LOCAL_SOURCE"
    if [[ "$MODE" == "link" ]]; then
        ln -sfn -- "$LOCAL_SOURCE" "$TARGET"
        printf 'Linked %s -> %s\n' "$TARGET" "$LOCAL_SOURCE"
    else
        cp -f -- "$LOCAL_SOURCE" "$TARGET"
        chmod 0755 -- "$TARGET"
        printf 'Installed %s\n' "$TARGET"
    fi
else
    if [[ "$MODE" == "link" ]]; then
        die "--link is only supported when running ./install.sh from a local git clone."
    fi
    TMP_FILE="$(mktemp "${TMPDIR:-${PREFIX}/tmp}/termux-new-tab.XXXXXX")"
    printf 'Downloading termux from %s...\n' "$RAW_URL"
    download_script "$TMP_FILE"
    cp -f -- "$TMP_FILE" "$TARGET"
    chmod 0755 -- "$TARGET"
    printf 'Installed %s\n' "$TARGET"
fi

case ":${PATH}:" in
    *":${INSTALL_DIR}:"*) ;;
    *)
        printf 'Warning: %s is not currently in your PATH.\n' "$INSTALL_DIR" >&2
        ;;
esac

printf 'Done! Try it now: termux new-tab\n'
