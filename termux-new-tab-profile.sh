# termux-new-tab: per-tab RAM optimization (runs on every Termux tab, including Tab #1)

# Reduce glibc multi-arena RSS fragmentation in multi-threaded tools/agents (e.g., glibc/proot)
export MALLOC_ARENA_MAX="${MALLOC_ARENA_MAX:-2}"

# Keep per-tab shell history lean and deduplicated
export HISTCONTROL="${HISTCONTROL:-ignoreboth:erasedups}"
: "${HISTSIZE:=500}"
: "${HISTFILESIZE:=1000}"
export HISTSIZE HISTFILESIZE
