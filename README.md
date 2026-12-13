# termux-new-tab

Open unlimited Termux tabs beyond the hardcoded 8-session UI limit directly from any shell — no root, no ADB, no `tmux` required.

## Why

Termux hardcodes an **8-tab limit** (`MAX_SESSIONS = 8`) on its sidebar **NEW SESSION** button and shows **"Max terminals reached"** when you try to open a 9th tab. Termux maintainers intentionally keep this cap and recommend using a terminal multiplexer like **`tmux`** or **`screen`** for more shells.

If you prefer native Termux sidebar tabs over multiplexer keybindings, `termux-new-tab` is a lightweight workaround to circumvent that 8-tab limit.

## Install

Run inside **Termux** on Android (installs to `$PREFIX/bin/termux` so it works across `bash`, `zsh`, `fish`, and `sh`):

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
```

Uninstall:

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
```

### Options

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

## How It Works

Termux enforces `MAX_SESSIONS = 8` only in the UI button (`TermuxTerminalSessionActivityClient.addNewSession()`), while `TermuxService` has no session cap. Running `am startservice -a com.termux.service_execute` inside Termux invokes `TermuxService` under the same Android UID—no root, ADB, or `allow-external-apps=true` needed—and passing `session_action=2` (switch) or `3` (background) avoids Android's *"Display over other apps"* permission toast.

> **Note:** Each active tab uses RAM (background `-b` tabs wait to fork `bash` until tapped). For split panes or detachable sessions, [`tmux`](https://github.com/tmux/tmux) (`pkg install tmux`) is still recommended.

## License

[MIT](LICENSE)
