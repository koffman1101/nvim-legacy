# nvim-legacy

Bring a clean, modern, IDE-like code editing experience to **legacy Vim (7.4+)** and **Neovim** environments—without plugin managers, bloat, or terminal escape-code corruption.

Designed specifically for **legacy Linux distributions (e.g., Ubuntu 16.04/18.04)**, **older VTE terminals (Terminator)**, **SSH sessions**, and **serial consoles (UART / `minicom` / `picocom` / `screen`)** where modern editors often break, lag, or print garbled escape sequences.

## Which File Should I Use? (Scope & Compatibility)

This repository provides two standalone configurations tailored to different environments:

### 1. `vimrc_legacy` — Classic Vim Edition (Drop-in `~/.vimrc`)
* **Supported Editors**: Classic **Vim 7.4 / 8.x / 9.x** (pure Vimscript, zero external plugins).
* **Target Environments**:
  * **Serial Consoles & UART Links**: Embedded Linux boards, routers, OpenWrt/Buildroot/Yocto targets connected via `/dev/ttyUSB0`, `minicom`, `picocom`, or `screen`.
  * **Legacy & Minimal Servers**: CentOS 7, Ubuntu 14.04/16.04/18.04, Docker containers, or air-gapped / rootless hosts where installing Neovim or `clangd` is not possible.
  * **High-Latency SSH**: Instant 0ms startup with zero virtual-text redraw overhead.
* **Dependencies**: **None** (uses `rg` and `python3` if present, automatically falls back to POSIX `find`/`grep`).

### 2. `install_nvim_legacy.sh` — Full Neovim Edition (Automated Setup Script)
* **Supported Editors**: **Neovim 0.8+** (single-file `init.lua`, zero third-party Lua plugins).
* **Target Environments**:
  * **Primary Linux Workstations**: Legacy Ubuntu (16.04/18.04) or modern Ubuntu/Debian desktops running older VTE terminals (such as Terminator) where modern Neovim TUI escape sequences cause screen artifacts.
  * **Heavy C/C++ & Shell Development**: Workstations where you want full **`clangd` LSP** semantic navigation, dashed scope indent guides (`<Space>I`), and external file modification popups (`W11`).
* **Dependencies**: Automatically installs/configures `nvim` (via Snap/apt), `ripgrep`, `clangd`, `shfmt`, and custom `nvim-256color` terminfo.

---

## Why `vimrc_legacy` Excels Over Serial Consoles & Legacy Terminals

- **Zero Terminal Query Handshakes**: Explicitly disables terminal version & cursor position queries (`t_RV=`, `t_u7=`, `t_CR=`) and alternate-screen switching (`t_ti=`, `t_te=`), preventing hangs and accidental Replace-mode (`R`) triggers over UART serial lines.
- **Low-Bandwidth & 256-Color Safe**: No virtual-text redraw storms, no `conceal` flicker, and clean high-contrast 256-color highlights that stay legible over slow serial links or `TERM=vt100` / `xterm-256color`.
- **Graceful Degradation**: Automatically accelerates with `rg` and `python3` when available, and seamlessly falls back to standard `find` and `grep` on minimal embedded systems.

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
- **Mixed Bash / HTML / JS / CSS Formatter (`:FormatBlock` / `<Space>f`)**: Formats nested HTML tags, `<script>` / `<style>` blocks, and Bash control structures (`$#` and `${#var}` safe) inside heredocs (`<< EOF`).
- **In-Place Global & Function-Scoped Highlighting**: Highlight symbols globally (`*`) or strictly within the enclosing function (`gl`), cleared cleanly with `<Esc>`.

## Keybindings Cheatsheet (`<Leader>` = `Space`)

| Keybinding | Mode | Edition | Action |
| :--- | :--- | :--- | :--- |
| `jk` | Insert | Both | Exit Insert mode (`<Esc>`) |
| `Ctrl + s` | Normal / Insert / Visual | Both | Save current file |
| `Space + Space` | Normal | Both | Multi-word fuzzy file finder (`:Find`) |
| `Space + /` | Normal | Both | Fast global text search (`:Grep` via `rg` / `grep`) |
| `Space + g` | Normal | Both | Live grep restricted to current filetype |
| `gd` | Normal | Both | Smart Go to Definition (`clangd` LSP or shebang-aware `rg`) |
| `Space + d` | Normal | Both | Fuzzy jump to symbol definition (space-separated tokens) |
| `gr` | Normal | Both | Find references / usages (excludes definitions) |
| `Space + o` | Normal | Both | Toggle Taglist-style left symbol outline sidebar |
| `*` / `gl` | Normal | Both | Highlight symbol globally (`*`) or within current function (`gl`) |
| `Space + f` | Normal / Visual | Both | Format whole Shell script (`shfmt`) or selected Bash/HTML/JS/CSS block |
| `Space + I` | Normal | Neovim | Cycle active dashed indent guide warm colors & auto-save |
| `Space + e` | Normal | Both | Toggle file explorer (`Lexplore`) |
| `Space + n` | Normal | Classic Vim | Toggle line numbers (`:setlocal number!`) for clean mouse copying |
| `Space + y` / `Space + p` | Normal / Visual | Both | Yank / Paste using system clipboard |
| `Space + R` | Normal | Both | Hot-reload config without restarting |
