# nvim-legacy

Bring a clean, modern, IDE-like code editing experience to **legacy Vim (7.4+)** and **Neovim** environments—without plugin managers, bloat, or terminal escape-code corruption.

## Origin Story

As a low-level systems engineer, I frequently spend long hours sitting in cramped, noisy server rooms with a laptop tethered over a **UART serial console**, debugging legacy C/C++ and Shell codebases on aging Linux systems.

In those environments, modern Neovim/Vim distributions simply cannot work: there is no internet access, no root permission, outdated runtimes (such as Vim 7.4 on Ubuntu 16.04 or CentOS 7), and slow serial links that choke on TrueColor, OSC sequences, and plugin managers.

**`nvim-legacy`** was born out of that exact field necessity:
- **`install_nvim_legacy.sh`**: One-command automated setup for your primary development workstation.
- **`vimrc_legacy`**: A single, self-contained `~/.vimrc` file you can drop directly into any target dev board, server, or serial environment—giving you instant IDE-like navigation and formatting with **zero heavy dependencies**.

---

## Which File Should I Use? (Scope & Compatibility)

### 1. `vimrc_legacy` — Classic Vim Edition (Drop-in `~/.vimrc`)
* **Supported Editors**: Classic **Vim 7.4 / 8.x / 9.x** (pure Vimscript, zero external plugins).
* **Target Environments**:
  * **Serial Consoles & UART Links**: Embedded Linux boards, routers, OpenWrt/Buildroot/Yocto targets connected via `/dev/ttyUSB0`, `minicom`, `picocom`, or `screen`.
  * **Legacy & Minimal Servers**: Ubuntu 14.04/16.04/18.04, CentOS 7, Docker containers, or air-gapped / rootless hosts where installing Neovim or `clangd` is not possible.
  * **High-Latency SSH**: Instant 0ms startup with zero virtual-text redraw overhead.
* **Dependencies**: **None** (uses `rg`, `python3`, and `xclip`/`xsel` if present, automatically falling back to POSIX `find`/`grep` and Vim registers).

### 2. `install_nvim_legacy.sh` — Full Neovim Edition (Automated Setup Script)
* **Supported Editors**: **Neovim 0.8+** (single-file `init.lua`, zero third-party Lua plugins).
* **Target Environments**:
  * **Primary Linux Workstations**: Legacy Ubuntu (16.04/18.04) or modern Ubuntu/Debian desktops running older VTE terminals (such as Terminator) where modern Neovim TUI escape sequences cause screen artifacts.
  * **Heavy C/C++ & Shell Development**: Workstations where you want full **`clangd` LSP** semantic navigation, dashed scope indent guides (`<Space>I`), and external file modification popups (`W11`).
* **Dependencies**: Automatically installs/configures `nvim`, `ripgrep`, `clangd`, `shfmt`, and custom `nvim-256color` terminfo.

---

## Why `vimrc_legacy` Excels Over Serial Consoles & Legacy Terminals

- **Zero Terminal Query Handshakes**: Explicitly disables terminal version & cursor position queries (`t_RV=`, `t_u7=`, `t_CR=`), preventing hangs and accidental Replace-mode (`R`) triggers over UART serial lines.
- **Legacy Scroll & Paste Protection**: Safely intercepts raw VTE scroll sequences (`OA`/`OB`) without enabling unstable mouse protocols, and auto-detects fast paste bursts in Vim 7.4 (`Reltime`) to prevent staircase indentation.
- **Non-Destructive Disk Reload (`W11`)**: Polls background file modifications without silently overwriting your buffer, preserving classic `W11` reload confirmation prompts.

## Quick Install

### Option 1: Classic Vim (`vimrc_legacy` — Zero Dependencies)

Copy directly to `~/.vimrc` on any legacy server, container, or embedded board (no `root` required):

```bash
curl -fsSL https://githubusercontent.com/koffman1101/nvim-legacy/main/vimrc_legacy -o ~/.vimrc
```

### Option 2: Full Neovim Setup (`install_nvim_legacy.sh`)

```bash
curl -fsSL https://githubusercontent.com/koffman1101/nvim-legacy/main/install_nvim_legacy.sh | bash
source ~/.bashrc
```

Or clone the repository locally:

```bash
git clone https://github.com/koffman1101/nvim-legacy.git
cd nvim-legacy
# For Classic Vim / Serial Consoles:
cp vimrc_legacy ~/.vimrc
# For Neovim Workstations:
chmod +x install_nvim_legacy.sh && ./install_nvim_legacy.sh
```

## Core Features

- **Vertical Fuzzy File Picker (`:Find` / `<Space><Space>`)**: Multi-word fuzzy matching with a clean, high-contrast vertical candidate list (`j`/`k` to select, `Enter` to open).
- **Shebang-Aware Shell Navigation (`gd` / `gr` / `<Space>d`)**: Automatically indexes extensionless shell scripts by skipping leading comments and inspecting the first code line for a valid shebang (`#!/bin/sh`, `#!/bin/bash`, etc.), while excluding `.log`, `.txt`, `.bak*`, and build artifacts.
- **Taglist-Style Symbol Outline (`<Space>o`)**: Built-in left sidebar supporting C/C++ (`#define` macros, structs, enums, functions, globals), Shell, JavaScript, and Markdown.
- **Mixed Bash / HTML / JS / CSS Formatter (`:FormatBlock` / `<Space>f`)**: Formats nested HTML tags, `<script>` / `<style>` blocks, and Bash control structures (`$#`, `${#var}`, and multi-line `\` continuations safe) inside heredocs (`<< EOF`).
- **In-Place Global & Function-Scoped Highlighting**: Highlight symbols globally (`*`) or strictly within the enclosing function (`gl`), cleared cleanly with `<Esc>`.

## Keybindings Cheatsheet (`<Leader>` = `Space`)

| Keybinding | Mode | Edition | Action |
| :--- | :--- | :--- | :--- |
| `jk` | Insert | Both | Exit Insert mode (`<Esc>`) |
| `Ctrl + s` | Normal / Insert / Visual | Both | Save current file |
| `Space + Space` | Normal | Both | Multi-word fuzzy file finder (`:Find`) |
| `Space + /` | Normal | Both | Fast global text search (`:Grep` via `rg` / `grep`) |
| `Space + g` | Normal | Both | Live grep restricted to current filetype |
| `gd` | Normal | Both | Smart Go to Definition (`clangd` LSP or strict definition regex) |
| `Space + d` | Normal | Both | Fuzzy jump to symbol definition (space-separated tokens) |
| `gr` | Normal | Both | Find references / usages (excludes definitions) |
| `Space + o` | Normal | Both | Toggle Taglist-style left symbol outline sidebar |
| `*` / `gl` | Normal | Both | Highlight symbol globally (`*`) or within current function (`gl`) |
| `Space + f` | Normal / Visual | Both | Format whole Shell script (`shfmt`) or selected Bash/HTML/JS/CSS block |
| `Space + I` | Normal | Neovim | Cycle active dashed indent guide warm colors & auto-save |
| `Space + e` | Normal | Both | Toggle file explorer (`Lexplore`) |
| `Space + n` | Normal | Classic Vim | Toggle line numbers (`:setlocal number!`) for clean mouse copying |
| `Space + y` / `Space + c` / `Space + p` | Normal / Visual | Both | Yank / Cut / Paste using system clipboard (`xclip`/`xsel` fallback) |
| `Space + R` | Normal | Both | Hot-reload config without restarting |
