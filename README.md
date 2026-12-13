# termux-new-tab

Open unlimited Termux tabs beyond the hardcoded 8-session UI limit directly from any shell — with built-in per-tab RAM optimization and killed-tab auto-recovery. No root, no ADB, no `tmux` required.

## Why

Termux hardcodes an **8-tab limit** (`MAX_SESSIONS = 8`) on its sidebar **NEW SESSION** button and shows **"Max terminals reached"** when you try to open a 9th tab. Termux maintainers intentionally keep this cap and recommend using a terminal multiplexer like **`tmux`** or **`screen`** for more shells.

If you prefer native Termux sidebar tabs over multiplexer keybindings, `termux-new-tab` is a lightweight workaround to circumvent that 8-tab limit while keeping every tab (including Tab #1) memory-efficient.

## Install

Run inside **Termux** on Android (installs to `$PREFIX/bin/termux` so it works across `bash`, `zsh`, `fish`, and `sh`):

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
```

Uninstall (removes `termux` and restores Termux defaults):

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash -s -- --uninstall
```

## Usage

```bash
termux new-tab                              # Open a new tab beyond 8 and switch to it
termux nt                                   # Short alias (or: termux tab)
termux new-tab -n "server"                  # Open a named tab
termux new-tab -b -n "worker"               # Add tab in sidebar without switching away
termux new-tab -c 3                         # Open 3 tabs at once
termux new-tab -d ~/projects/app -n "app"   # Open in a specific directory
termux new-tab -n "logs" --reuse            # Focus existing tab by name, or create it
termux new-tab -n "top" -- top              # Run a command inside a new tab
termux recover                              # Manually restore Android-killed tabs
termux recover --clear                      # Discard saved killed tabs
termux reset                                # Revert RAM optimizations to stock Termux defaults
```

### Options (`new-tab`)

| Option | Description |
| :--- | :--- |
| `-n, --name <title>` | Set tab title in the sidebar |
| `-d, --dir <path>` | Start the new tab in a specific directory |
| `-b, --background` | Add tab silently without switching focus (`--no-switch`) |
| `-c, --count <N>` | Open `N` tabs at once (default: `1`) |
| `-r, --reuse` | With `--name`, reuse an existing tab instead of duplicating |
| `--failsafe` | Open a failsafe session |
| `-q, --quiet` | Suppress output on success |
| `-- <cmd> [args...]` | Run a command inside the new tab |

## Built-In Optimization & Auto-Recovery

Bundled automatically by `install.sh` for **every Termux tab (including Tab #1)** without slowing down AI agents or touching `~/.bashrc`:

- **50% less Termux Java heap per tab:** Sets `terminal-transcript-rows = 1000` (down from `2000`, still ~25–30 screens of scrollback) and `delete-tmpdir-files-older-than-x-days-on-exit = 1` in `~/.termux/termux.properties` (skipped if you already set them).
- **Lower agent RAM fragmentation:** Installs `$PREFIX/etc/profile.d/termux-new-tab.sh` setting `MALLOC_ARENA_MAX=2` (reduces glibc arena bloat in multi-threaded tools/agents) and deduplicated shell history (`HISTCONTROL=ignoreboth:erasedups`).
- **Single-process `-d` tabs & lazy `-b` tabs:** `-d` launches a single interactive `bash` process directly, and `-b` tabs wait to fork `bash` until you tap them.
- **Zero-daemon `SIGKILL` auto-recovery:** Tracks each tab's name and folder with zero background daemons. Tabs closed normally with `exit` are removed; if Android kills Termux (`signal 9`), reopening Termux automatically restores the killed tabs lazily in the sidebar (`-b`).
- **Easy revert:** Run `termux reset` anytime to restore stock Termux defaults while keeping `termux new-tab` installed.

## Preventing Android Tab Kills (Android 12+)

Non-root scripts cannot change Android OS settings. To prevent Android from killing background tabs (`signal 9`):

1. **Settings → Apps → Termux → Battery → Unrestricted**
2. **Settings → Developer options → Disable child process restrictions → ON**  
   *(If you keep Developer options OFF for banking apps, apply once via ADB instead—it persists across reboots:*  
   `adb shell device_config set_sync_disabled_for_tests persistent && adb shell device_config put activity_manager max_phantom_processes 2147483647` *)*

## How It Works

Termux enforces `MAX_SESSIONS = 8` only in the UI button (`TermuxTerminalSessionActivityClient.addNewSession()`), while `TermuxService` has no session cap. Running `am startservice -a com.termux.service_execute` inside Termux invokes `TermuxService` under the same Android UID—no root, ADB, or `allow-external-apps=true` needed—and passing `session_action=2` (switch) or `3` (background) avoids Android's *"Display over other apps"* permission toast.

> **Note:** For split panes or detachable sessions, [`tmux`](https://github.com/tmux/tmux) (`pkg install tmux`) is still recommended.

## License

[MIT](LICENSE)
