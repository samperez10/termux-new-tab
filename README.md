# termux-new-tab

[![Platform: Termux (Android)](https://img.shields.io/badge/Platform-Termux%20(Android)-brightgreen)](#requirements)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?logo=gnubash&logoColor=white)](#usage)
[![Root: Not Required](https://img.shields.io/badge/Root-Not%20Required-blue)](#why-this-exists)
[![Dependencies: None](https://img.shields.io/badge/Dependencies-Zero-informational)](#requirements)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow)](LICENSE)

**Open unlimited Termux tabs beyond the hardcoded 8-session UI limit directly from any shell** — a lightweight, zero-root workaround when you want more than 8 native Termux sidebar tabs without switching to `tmux`.

---

## Quick Install (One-Line)

Run inside **Termux** on Android:

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
```

Then open a 9th, 10th, or 15th tab anytime:

```bash
termux new-tab
```

> **Termux only:** The installer verifies it is running inside native Termux (`$TERMUX_VERSION`, `$PREFIX/bin`, and `am`) and installs globally into `$PREFIX/bin/termux` so it works across **every** Termux shell (`bash`, `zsh`, `fish`, `sh`, and scripts).

---

## Why This Exists

By default, **Termux does not allow opening more than 8 tabs** from the sidebar **NEW SESSION** button or keyboard shortcut. The limit (`private static final int MAX_SESSIONS = 8`) is hardcoded in `TermuxTerminalSessionActivityClient.java`, showing a **"Max terminals reached"** dialog when you try to open a 9th session.

Termux maintainers intentionally keep this UI cap and **officially recommend using a terminal multiplexer** such as **`tmux`**, **`screen`**, or **`zellij`** when you need more concurrent shells inside a single session.

However, if you prefer **native Termux sidebar tabs** (tap-to-switch on touchscreens, zero multiplexer keybindings) and want to circumvent the 8-tab limit, **`termux-new-tab`** provides a clean, official-intent workaround—no root, no ADB, no `allow-external-apps=true`, and no extra Android permissions required.

---

## Features

- **Bypass the 8-tab UI cap** — open 9, 10, 15+ native Termux sidebar tabs directly from your terminal.
- **Zero root / Zero ADB** — uses Termux's own bundled `am` tool under the same Android UID.
- **No annoying permission toasts** — uses `session_action=2` / `session_action=3` so Termux never prompts for *"Display over other apps"* permission.
- **No `termux.properties` tweaks** — does not require `allow-external-apps=true`.
- **Works in every Termux shell** — installed to `$PREFIX/bin/termux` (`bash`, `zsh`, `fish`, `sh`, scripts).
- **Rich tab controls** — custom tab names, background creation (lazy shell startup), batch creation, custom working directories, tab reuse by name, failsafe mode, and running commands directly in a new tab.
- **Zero external dependencies** — pure Bash script (~240 lines).

---

## Usage

```bash
# Open a new tab beyond 8 and switch to it immediately
termux new-tab

# Short aliases
termux nt
termux tab

# Open a named tab in the sidebar
termux new-tab -n "server"

# Add a tab in the sidebar without switching away from your current tab
termux new-tab -b -n "worker"

# Open multiple tabs at once
termux new-tab -c 3
termux new-tab -c 3 -n "node"       # Creates node-1, node-2, node-3

# Open a tab in a specific working directory
termux new-tab -d ~/projects/my-app -n "my-app"

# Focus an existing tab by name (or create it if it doesn't exist yet)
termux new-tab -n "logs" --reuse

# Run a command directly inside a new tab
termux new-tab -n "monitor" -- top

# Open a failsafe session
termux new-tab --failsafe
```

### Command & Options Reference

| Subcommand / Alias | Description |
| :--- | :--- |
| `termux new-tab` | Open one or more new Termux tabs |
| `termux nt` / `termux tab` | Short aliases for `new-tab` |
| `termux --help` / `help` | Show usage help |
| `termux --version` / `version` | Show installed version |

| Option | Argument | Description |
| :--- | :--- | :--- |
| `-n`, `--name` | `<title>` | Set a custom tab title in the Termux sidebar |
| `-d`, `--dir` | `<path>` | Start the new tab in a specific directory (preserves your shell config) |
| `-b`, `--background` | — | Create the tab in the sidebar without switching focus (`--no-switch`) |
| `-c`, `--count` | `<N>` | Open `N` tabs in one command (default: `1`) |
| `-r`, `--reuse` | — | With `--name`, reuse an existing tab of that name instead of duplicating |
| `--failsafe` | — | Open a Termux failsafe session |
| `-q`, `--quiet` | — | Suppress status output on success |
| `--` | `<cmd> [args...]` | Execute a specific command or binary inside the new tab |

---

## Installation Options

### 1. One-Line Remote Install (Recommended)

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash
```

Install to a custom directory (for example `~/.local/bin`):

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash -s -- --prefix ~/.local/bin
```

### 2. Manual Install (Git Clone)

```bash
git clone https://github.com/samperez10/termux-new-tab.git
cd termux-new-tab
./install.sh          # Copies to $PREFIX/bin/termux
# or:
./install.sh --link   # Symlinks $PREFIX/bin/termux to this repo
```

### Uninstall

One-line uninstall:

```bash
curl -fsSL https://raw.githubusercontent.com/samperez10/termux-new-tab/main/install.sh | bash -s -- --uninstall
```

Or from a local clone:

```bash
./install.sh --uninstall
```

---

## How It Works

Termux's 8-session cap lives **only in the UI client** (`TermuxTerminalSessionActivityClient.addNewSession()`), not inside `TermuxService`. `TermuxService` stores sessions in an unbounded list (`mShellManager.mTermuxSessions`) and exposes `com.termux.service_execute` to handle execution intents (the same internal path used by *"Share to Termux → Open directory"*).

```mermaid
flowchart LR
    A["Sidebar 'NEW SESSION' button"] --> B["TermuxTerminalSessionActivityClient.addNewSession()"]
    B --> C{"sessions >= 8?"}
    C -- Yes --> D["Blocked: Max terminals reached"]
    C -- No --> E["TermuxService.createTermuxSession()"]

    F["termux new-tab"] --> G["am startservice -a com.termux.service_execute"]
    G --> H["TermuxService.actionServiceExecute()"]
    H --> E
    E --> I["Session added to mTermuxSessions (unbounded) & sidebar updated"]
```

Key technical details:
- **Same-UID access:** Even though `TermuxService` is `android:exported="false"`, running `am startservice` from inside Termux executes under the exact same Android UID (`com.termux`), so Android allows it directly without `allow-external-apps=true` or root.
- **No "Display over other apps" toast:** Passing `com.termux.execute.session_action="2"` (switch) or `"3"` (background) updates the active session directly in `TermuxActivity` without calling `startTermuxActivity()`, completely avoiding Android 10+'s `SYSTEM_ALERT_WINDOW` check and toast.
- **Lazy background startup:** Tabs created with `-b` / `--background` appear in the sidebar immediately and wait to fork `bash` until you tap them, keeping memory overhead near zero until used.

---

## Requirements

- **Termux** on Android (tested on F-Droid builds, e.g. `0.119.0-beta.3`)
- Built-in `bash` and Termux `am` (`termux-am`, included by default in Termux)
- `curl` or `wget` (only needed for the one-line remote installer)

---

## Good to Know

- **Memory usage:** Termux caps UI sessions at 8 primarily to protect low-RAM Android devices. Each active interactive tab spawns its own shell process, so monitor RAM if you keep dozens of heavy sessions running simultaneously.
- **When to still use `tmux`:** If you need **split panes**, **scriptable layouts**, or **sessions that survive detach/reattach**, terminal multiplexers like [`tmux`](https://github.com/tmux/tmux) (`pkg install tmux`) or `screen` are still the best tool—and pair nicely with `termux new-tab`.

---

## License

MIT License — see [LICENSE](LICENSE) for details.

---

<sub>Keywords: Termux unlimited tabs · Termux bypass 8 session limit · Termux max terminals reached fix · open more than 8 tabs in Termux · Termux new session CLI · Termux tmux alternative · Termux sidebar tabs workaround · Android terminal bash script</sub>
