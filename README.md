# nvim-legacy

Zero-dependency, single-script modern Neovim setup tailored for legacy Ubuntu & VTE terminals (such as Terminator on Ubuntu 16.04/18.04), built for C/C++, Shell, and embedded Linux development.

## Key Features

- **Legacy Terminal Compatibility**: Compiles a custom `nvim-256color` terminfo (`Ss@`, `Se@`, `Cs@`, `Cr@`) and disables unsupported OSC / DECSCUSR escape sequences to eliminate screen artifacts and stray escape codes on legacy VTE terminals.
- **Zero External Plugin Dependencies**: Pure single-file `init.lua` + `ripgrep` (`rg`) and `clangd`. Instant startup, zero plugin manager overhead, and offline-friendly.
- **Shebang-Aware Shell Navigation**: Automatically indexes extensionless shell scripts by skipping leading comments and checking the first code line for a valid shebang (`#!/bin/sh`, `#!/bin/bash`, etc.), while excluding `.log`, `.txt`, `.bak*`, and build artifacts.
- **Embedded HTML / JS / CSS Support**: Full syntax highlighting and smart indentation formatting (`FormatBlock`) for HTML, JavaScript, and CSS embedded inside Bash heredocs (`<< EOF`).
- **Taglist-Style Symbol Outline**: Built-in left sidebar (`<Space>o`) supporting C/C++ (`clangd` LSP + fallback parser for `#define` macros, structs, enums, functions, globals), Shell, JavaScript, and Markdown.
- **Interactive Scope Indent Guides**: Dashed vertical indent guides with active block highlighting and a live warm-color cycler (`<Space>I`) that persists your choice automatically.

## Quick Install

Run the setup script directly on any Ubuntu / Debian machine:

```bash
curl -fsSL https://githubusercontent.com/koffman1101/nvim-legacy/main/install_nvim_legacy.sh | bash
source ~/.bashrc
```

Or clone and run locally:

```bash
git clone https://github.com/koffman1101/nvim-legacy.git
cd nvim-legacy
chmod +x install_nvim_legacy.sh && ./install_nvim_legacy.sh
source ~/.bashrc
```

## Keybindings Cheatsheet (`<Leader>` = `Space`)

| Keybinding | Mode | Action |
| :--- | :--- | :--- |
| `jk` | Insert | Exit Insert mode (`<Esc>`) |
| `Ctrl + s` | Normal / Insert / Visual | Save current file |
| `Space + Space` | Normal | Multi-word fuzzy file finder (`:Find`) |
| `Space + /` | Normal | Fast global text search (`:Grep` via `rg`) |
| `Space + g` | Normal | Live grep restricted to current filetype |
| `gd` | Normal | Smart Go to Definition (LSP or shebang-aware `rg`) |
| `Space + d` | Normal | Fuzzy jump to symbol definition (space-separated tokens) |
| `gr` | Normal | Find references / usages (excludes definitions) |
| `Space + o` | Normal | Toggle Taglist-style left symbol outline sidebar |
| `*` / `gl` | Normal | Highlight symbol globally (`*`) or within current function (`gl`) |
| `Space + f` | Normal / Visual | Format whole Shell script (`shfmt`) or selected HTML/JS/CSS block |
| `Space + I` | Normal | Cycle active indent guide warm colors & auto-save |
| `Space + e` | Normal | Toggle file explorer (`Lexplore`) |
| `Space + y` / `Space + p` | Normal / Visual | Yank / Paste using system clipboard |
| `Space + R` | Normal | Hot-reload `init.lua` without restarting |
