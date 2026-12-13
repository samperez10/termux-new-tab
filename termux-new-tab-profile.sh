# termux-new-tab: per-tab RAM optimization & zero-daemon killed-tab recovery
# Installed to $PREFIX/etc/profile.d/termux-new-tab.sh (runs on every Termux tab, including Tab #1)

# Reduce glibc multi-arena RSS fragmentation in multi-threaded tools/agents (e.g., glibc/proot)
export MALLOC_ARENA_MAX="${MALLOC_ARENA_MAX:-2}"

# Keep per-tab shell history lean and deduplicated
export HISTCONTROL="${HISTCONTROL:-ignoreboth:erasedups}"
: "${HISTSIZE:=500}"
: "${HISTFILESIZE:=1000}"
export HISTSIZE HISTFILESIZE

# Track only interactive top-level bash Termux tabs (direct children of com.termux)
if [ -n "${BASH_VERSION:-}" ]; then
    case "$-" in
        *i*)
            if [ -n "${TERMUX_APP__PID:-}" ] && [ "${PPID:-0}" = "$TERMUX_APP__PID" ] && [ -z "${_TNT_TRACKED:-}" ]; then
                _TNT_TRACKED=1
                _TNT_SESS_DIR="${HOME}/.cache/termux-new-tab/sessions"
                _TNT_SESS_FILE="${_TNT_SESS_DIR}/$$"
                _TNT_LAST_PWD=""

                mkdir -p -- "$_TNT_SESS_DIR" 2>/dev/null || true

                _tnt_write_state() {
                    [ "$PWD" = "$_TNT_LAST_PWD" ] && return 0
                    _TNT_LAST_PWD="$PWD"
                    printf '%s\n%s\n' "${TERMUX_TAB_NAME:-}" "$PWD" > "$_TNT_SESS_FILE" 2>/dev/null || true
                }

                _tnt_cleanup() {
                    rm -f -- "$_TNT_SESS_FILE" 2>/dev/null || true
                }

                # Check if previous tabs were SIGKILLed by Android before registering this Tab #1
                if [ -d "$_TNT_SESS_DIR" ] && command -v termux >/dev/null 2>&1; then
                    _tnt_live=0
                    _tnt_dead=0
                    for _tnt_f in "$_TNT_SESS_DIR"/*; do
                        [ -f "$_tnt_f" ] || continue
                        _tnt_pid="${_tnt_f##*/}"
                        case "$_tnt_pid" in
                            ''|*[!0-9]*) continue ;;
                        esac
                        [ "$_tnt_pid" = "$$" ] && continue
                        if kill -0 "$_tnt_pid" 2>/dev/null; then
                            _tnt_live=$((_tnt_live + 1))
                        else
                            _tnt_dead=$((_tnt_dead + 1))
                        fi
                    done
                    if [ "$_tnt_live" -eq 0 ] && [ "$_tnt_dead" -gt 0 ]; then
                        termux recover --auto 2>/dev/null || true
                    fi
                    unset _tnt_live _tnt_dead _tnt_f _tnt_pid
                fi

                _tnt_write_state
                trap '_tnt_cleanup' EXIT

                case ";${PROMPT_COMMAND:-};" in
                    *";_tnt_write_state;"*) ;;
                    *)
                        if [ -n "${PROMPT_COMMAND:-}" ]; then
                            PROMPT_COMMAND="_tnt_write_state; ${PROMPT_COMMAND}"
                        else
                            PROMPT_COMMAND="_tnt_write_state"
                        fi
                        ;;
                esac
            fi
            ;;
    esac
fi
