# termux-new-tab

Open unlimited Termux tabs beyond the hardcoded 8-session UI limit directly from any shell — with built-in per-tab RAM optimization for every tab. No root, no ADB, no `tmux` required.

## Why

Termux hardcodes an **8-tab limit** (`MAX_SESSIONS = 8`) on its sidebar **NEW SESSION** button and shows **"Max terminals reached"** when you try to open a 9th tab. Termux maintainers intentionally keep this cap and recommend using a terminal multiplexer like **`tmux`** or **`screen`** for more shells.

If you prefer native Termux sidebar tabs over multiplexer keybindings, `termux-new-tab` is a lightweight workaround to circumvent that 8-tab limit while keeping every tab (including Tab #1) memory-efficient.

## Install

Run inside **Termux** on Android (installs to `$PREFIX/bin/termux` so it works across `bash`, `zsh`, `fish`, and `sh`):

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
```

Uninstall (removes `termux` and restores stock Termux defaults):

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

## Built-In Per-Tab RAM Optimization

Bundled automatically by `install.sh` for **every Termux tab (including Tab #1)** without slowing down AI agents or touching `~/.bashrc`:

- **50% less Termux Java heap per tab:** Sets `terminal-transcript-rows = 1000` (down from `2000`, still ~25–30 screens of scrollback) and `delete-tmpdir-files-older-than-x-days-on-exit = 1` in `~/.termux/termux.properties` (skipped if you already configured them).
- **Lower agent RAM fragmentation:** Installs `$PREFIX/etc/profile.d/termux-new-tab.sh` setting `MALLOC_ARENA_MAX=2` (reduces glibc arena bloat in multi-threaded tools/agents) and deduplicated shell history (`HISTCONTROL=ignoreboth:erasedups`).
- **Single-process `-d` & lazy `-b` tabs:** `-d` launches a single interactive `bash` process directly, and `-b` tabs wait to fork `bash` until you tap them.
- **Easy revert:** Run `termux reset` anytime to restore stock Termux defaults while keeping `termux new-tab` installed.

## Preventing Android Tab Kills (`signal 9`)

Android 12+ enforces a device-wide 32-process Phantom Process Killer and background battery limits that non-root scripts cannot change. To stop Android from killing Termux tabs:

1. **Settings → Apps → Termux → Battery → Unrestricted** *(does not require Developer options)*
2. **Disable Android's Phantom Process Killer** *(device-wide setting; pick one)*:
   - **Android 14+ toggle:** **Settings → Developer options → Disable child process restrictions → ON**
   - **Android 12L–16 via ADB** *(persists across reboots even with Developer options turned back OFF)*:
     ```bash
     adb shell "settings put global settings_enable_monitor_phantom_procs false"
     ```
   - **Original Android 12 via ADB:**
     ```bash
     adb shell "/system/bin/device_config set_sync_disabled_for_tests persistent && /system/bin/device_config put activity_manager max_phantom_processes 2147483647"
     ```

## How It Works

Termux enforces `MAX_SESSIONS = 8` only in the UI button (`TermuxTerminalSessionActivityClient.addNewSession()`), while `TermuxService` has no session cap. Running `am startservice -a com.termux.service_execute` inside Termux invokes `TermuxService` under the same Android UID—no root, ADB, or `allow-external-apps=true` needed—and passing `session_action=2` (switch) or `3` (background) avoids Android's *"Display over other apps"* permission toast.

> **Note:** For split panes or detachable sessions, [`tmux`](https://github.com/tmux/tmux) (`pkg install tmux`) is still recommended.

## License

[MIT](LICENSE)
