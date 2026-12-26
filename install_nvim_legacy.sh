cat << 'EOF' > install_nvim_legacy.sh
#!/usr/bin/env bash
set -o pipefail

echo "=================================================="
echo " Starting Clean & Fast Neovim Setup (Legacy-Safe)"
echo "=================================================="

# 1. Install essential system utilities (fault-tolerant for Ubuntu 16.04 / 18.04 / 20.04+)
echo "[1/5] Installing system utilities (ripgrep, bear, clangd, xclip, ncurses-bin)..."
sudo apt-get update -y || echo "[WARN] apt update had warnings, continuing..."
for pkg in build-essential git curl unzip bear xclip ripgrep fd-find clangd ncurses-bin; do
    sudo apt-get install -y "$pkg" 2>/dev/null || true
done
command -v clangd >/dev/null 2>&1 || sudo snap install clangd --classic 2>/dev/null || true
command -v rg >/dev/null 2>&1 || sudo snap install ripgrep --classic 2>/dev/null || sudo snap install ripgrep 2>/dev/null || true

if ! command -v rg >/dev/null 2>&1; then
    mkdir -p "$HOME/.local/bin"
    RG_VER="14.1.1"
    RG_PKG="ripgrep-${RG_VER}-x86_64-unknown-linux-musl"
    if wget -q -c "https://github.com{RG_VER}/${RG_PKG}.tar.gz" -O "/tmp/${RG_PKG}.tar.gz"; then
        tar -xzf "/tmp/${RG_PKG}.tar.gz" -C /tmp
        cp "/tmp/${RG_PKG}/rg" "$HOME/.local/bin/"
        chmod +x "$HOME/.local/bin/rg"
        rm -rf "/tmp/${RG_PKG}.tar.gz" "/tmp/${RG_PKG}"
    fi
fi

# 2. Install Neovim via Snap & pin revision to prevent unexpected upstream TUI regressions
echo "[2/5] Installing Neovim..."
if command -v snap >/dev/null 2>&1; then
    sudo rm -f /usr/local/bin/nvim
    sudo snap install nvim --classic || true
    sudo snap refresh --hold nvim 2>/dev/null || true
fi

# 3. Compile custom terminfo (nvim-256color) & create ~/.local/bin/nvim wrapper
echo "[3/5] Building legacy-safe terminfo (nvim-256color) & wrapper..."
cat << 'TI_EOF' > /tmp/nvim-term.ti
nvim-256color|xterm-256color without DECSCUSR for legacy VTE,
    use=xterm-256color,
    Ss@,
    Se@,
    Cs@,
    Cr@,
TI_EOF
tic -x /tmp/nvim-term.ti && rm -f /tmp/nvim-term.ti

mkdir -p "$HOME/.local/bin"
cat << 'WRAP_EOF' > "$HOME/.local/bin/nvim"
#!/bin/bash
export TERM=nvim-256color
exec /snap/bin/nvim "$@"
WRAP_EOF
chmod +x "$HOME/.local/bin/nvim"

grep -q 'export PATH="$HOME/.local/bin:$PATH"' "$HOME/.bashrc" 2>/dev/null || echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
sed -i '/alias nvim=/d' "$HOME/.bashrc" 2>/dev/null || true

export PATH="$HOME/.local/bin:/snap/bin:$PATH"
hash -r

# 4. Write clean, zero-dependency ~/.config/nvim/init.lua
echo "[4/5] Writing clean Neovim configuration..."
if [ -d "$HOME/.config/nvim" ]; then
    mv "$HOME/.config/nvim" "$HOME/.config/nvim.bak.$(date +%Y%m%d%H%M%S)"
fi
mkdir -p "$HOME/.config/nvim/after/syntax"

cat << 'LUA_EOF' > "$HOME/.config/nvim/init.lua"
-- 1. Legacy VTE / Terminator compatibility (256-color, no cursor escape sequences)
vim.opt.ttimeoutlen = 10
vim.opt.timeoutlen = 1000
vim.opt.guicursor = ""
vim.opt.termguicolors = false

-- 2. Native full-color syntax highlighting & default colorscheme on dark-grey terminal background
vim.cmd("syntax on")
vim.cmd("packadd! matchit")
vim.opt.background = "dark"
vim.cmd("colorscheme habamax")
vim.g.c_gnu = 1
vim.g.c_functions = 1
vim.g.c_syntax_for_h = 1

-- 3. Line numbers, 4-space indentation, and classic Vim ergonomics
vim.opt.number = true
vim.opt.relativenumber = false
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.expandtab = true
vim.opt.ignorecase = false
vim.opt.smartcase = false
vim.opt.wildmenu = true
vim.opt.shortmess:append("A")
vim.opt.wildmode = "longest:full,full"
vim.opt.path:append({ ".", "./include", "./lib", "./executive" })
vim.opt.wildignore:append({ "*.o", "*.d", "*.so", "*.a", ".svn/*", ".git/*" })
vim.g.mapleader = " "
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.writebackup = false
vim.g.is_bash = 1

-- Transparent terminal background + clear line numbers & function/variable colors
local function set_colors()
  vim.api.nvim_set_hl(0, "LineNr", { ctermfg = 74 })
  vim.api.nvim_set_hl(0, "CursorLineNr", { ctermfg = 214, bold = true })
  vim.api.nvim_set_hl(0, "Function", { ctermfg = 229, bold = true })
  vim.api.nvim_set_hl(0, "Identifier", { ctermfg = 150 })
  pcall(vim.cmd, [[
    syntax match cCustomFunc /\<[a-zA-Z_][a-zA-Z0-9_]*\>\s*(\@=/
    hi def link cCustomFunc Function
  ]])
end
set_colors()
vim.api.nvim_create_autocmd({ "ColorScheme", "FileType", "BufReadPost" }, { callback = set_colors })

-- 4. Personal keybindings (jk-escape, Ctrl+s save, Space+Space fast find, Space+/ grep, Space+e tree)
local map = vim.keymap.set
map("i", "jk", "<Esc>")
map({ "i", "n", "x" }, "<C-s>", "<cmd>w<cr><esc>")
map("n", "<leader>R", function()
  vim.cmd("source $MYVIMRC")
  vim.cmd("silent! e")
  print("[Config] Reloaded init.lua & refreshed current buffer!")
end, { desc = "Reload Neovim Config" })

map({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank line to system clipboard" })
map({ "n", "x" }, "<leader>p", '"+p', { desc = "Paste from system clipboard" })
map({ "n", "x" }, "<leader>P", '"+P', { desc = "Paste before from system clipboard" })

vim.g.netrw_banner = 0
vim.g.netrw_liststyle = 3
vim.g.netrw_winsize = 25
map("n", "<leader>e", "<cmd>Lexplore<cr>", { desc = "File Explorer" })
EOF
cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF2' >> "$HOME/.config/nvim/init.lua"
-- 5. True multi-word fuzzy finder (parses full cmdline across spaces, excludes toolchains, ranks best match #1)
local function fast_find_files(arglead, cmdline)
  local raw = cmdline:gsub("^%s*Find%s+", "")
  local words = vim.split(raw:lower(), "%s+", { trimempty = true })
  local cmd = vim.fn.executable("rg") == 1
    and { "rg", "--files", "--hidden", "--max-depth", "10", "--glob", "!toolchains", "--glob", "!output", "--glob", "!.svn", "--glob", "!.git", "--glob", "!*.o", "--glob", "!*.d", "--glob", "!*.so", "--glob", "!*.a" }
    or { "find", "-P", ".", "-maxdepth", "8", "-not", "-path", "./toolchains*", "-not", "-path", "./output*", "-not", "-path", "*/.svn*", "-not", "-path", "*/.git*", "-not", "-name", "*.o", "-not", "-name", "*.d", "-type", "f" }
  local files = vim.fn.systemlist(cmd)
  local scored = {}
  for _, f in ipairs(files) do
    local clean = f:gsub("^%./", "")
    local lclean = clean:lower()
    local ok = true
    local last_pos = 0
    local in_order = true
    for _, w in ipairs(words) do
      local s_idx = lclean:find(w, 1, true)
      if not s_idx then
        ok = false
        break
      end
      if s_idx < last_pos then in_order = false end
      last_pos = s_idx
    end
    if ok then
      local fname = (lclean:match("([^/]+)$") or lclean)
      local score = 1000 - #clean
      for _, w in ipairs(words) do
        if fname:find(w, 1, true) then score = score + 600 end
      end
      if in_order then score = score + 200 end
      table.insert(scored, { path = clean, score = score })
    end
  end
  table.sort(scored, function(a, b) return a.score > b.score end)
  local res = {}
  for i = 1, math.min(50, #scored) do
    table.insert(res, scored[i].path)
  end
  return res
end

vim.api.nvim_create_user_command("Find", function(opts)
  if #opts.fargs > 0 then
    local target = opts.fargs[#opts.fargs]
    if vim.fn.filereadable(target) == 0 then
      local matches = fast_find_files("", "Find " .. table.concat(opts.fargs, " "))
      if #matches > 0 then target = matches[1] end
    end
    vim.cmd("edit " .. vim.fn.fnameescape(target))
  end
end, {
  nargs = "*",
  complete = function(arglead, cmdline) return fast_find_files(arglead, cmdline) end,
})
vim.keymap.set("n", "<leader><space>", ":Find ", { desc = "Fast Find File (rg)" })

-- Fast global text grep via rg (skips toolchains/output/minified JS, opens Quickfix list)
vim.api.nvim_create_user_command("Grep", function(opts)
  if opts.args == "" then return end
  local cmd = vim.fn.executable("rg") == 1
    and {
      "rg", "--vimgrep", "--smart-case", "--max-columns", "300", "--max-columns-preview",
      "--glob", "!toolchains", "--glob", "!output", "--glob", "!.svn", "--glob", "!.git",
      "--glob", "!*.o", "--glob", "!*.d", "--glob", "!*.so", "--glob", "!*.a", "--glob", "!tags",
      opts.args
    }
    or { "grep", "-rnI", "--exclude-dir=toolchains", "--exclude-dir=output", "--exclude-dir=.svn", "--exclude-dir=.git", "--exclude=tags", opts.args, "." }

  local lines = vim.fn.systemlist(cmd)
  if #lines == 0 then
    print("[Grep] No matches found for: " .. opts.args)
    return
  end
  if #lines > 300 then
    local trimmed = {}
    for i = 1, 300 do trimmed[i] = lines[i] end
    lines = trimmed
  end
  vim.fn.setqflist({}, " ", { title = "Grep: " .. opts.args, lines = lines })
  vim.cmd("copen")
end, { nargs = "+" })
vim.keymap.set("n", "<leader>/", ":Grep ", { desc = "Fast Grep Text (rg)" })

-- 6. Legacy cscope-compatible command (:cs f c <func> / :cs f s <sym>)
vim.api.nvim_create_user_command("Cs", function(opts)
  local parts = vim.split(opts.args, "%s+")
  local query_type, sym = parts[1], parts[2]
  if not sym or sym == "" then
    print("Usage: :cs f c <func_name>  or  :cs f s <symbol>")
    return
  end
  local pattern = (query_type == "c")
    and ("(^|[\\s;&|(])" .. sym .. "(\\s*\\(|\\s|$)")
    or ("\\b" .. sym .. "\\b")
  local cmd = vim.fn.executable("rg") == 1
    and { "rg", "--vimgrep", "--smart-case", "--glob", "!.svn", "--glob", "!.git", pattern }
    or { "grep", "-rnE", "--exclude-dir=.svn", "--exclude-dir=.git", "--exclude=*.o", "--exclude=*.d", pattern, "." }
  local lines = vim.fn.systemlist(cmd)
  if #lines == 0 then
    print("No matches found for: " .. sym)
    return
  end
  vim.fn.setqflist({}, " ", { title = "cscope [" .. query_type .. "] " .. sym, lines = lines })
  vim.cmd("copen")
end, { nargs = "+" })

vim.cmd("cnoreabbrev <expr> cs getcmdtype() == ':' && getcmdline() =~ '^cs\\>' ? 'Cs' : 'cs'")

-- 7. Native clangd LSP integration
vim.diagnostic.config({ virtual_text = false, signs = false, underline = false })
if vim.fn.executable("clangd") == 1 then
  vim.api.nvim_create_autocmd("FileType", {
    pattern = { "c", "cpp", "objc", "objcpp" },
    callback = function()
      vim.lsp.start({
        name = "clangd",
        cmd = { "clangd", "--background-index", "--clang-tidy=false", "--header-insertion=never", "--query-driver=/usr/bin/gcc,/usr/bin/g++" },
        root_dir = vim.fs.root(0, { "compile_commands.json", ".svn", ".git" }) or vim.fn.getcwd(),
        on_attach = function(client, bufnr)
          client.server_capabilities.semanticTokensProvider = nil
          if vim.lsp.inlay_hint then vim.lsp.inlay_hint.enable(false, { bufnr = bufnr }) end
          local bmap = function(lhs, rhs) vim.keymap.set("n", lhs, rhs, { buffer = bufnr }) end
          bmap("gd", vim.lsp.buf.definition)
          bmap("gr", function() vim.lsp.buf.references({ includeDeclaration = false }) end)
          bmap("K", vim.lsp.buf.hover)
          bmap("<leader>cd", vim.diagnostic.open_float)
        end,
      })
    end,
  })
end

-- 8. Auto-save and restore last session per working directory when running bare `nvim`
local session_dir = vim.fn.stdpath("state") .. "/sessions"
vim.fn.mkdir(session_dir, "p")
vim.opt.sessionoptions = { "buffers", "curdir", "folds", "help", "tabpages", "winsize", "winpos", "terminal", "localoptions" }

local function get_session_file()
  local cwd = vim.fn.getcwd():gsub("[^a-zA-Z0-9_-]", "_")
  return session_dir .. "/" .. cwd .. ".vim"
end

vim.api.nvim_create_autocmd("VimLeavePre", {
  callback = function()
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) ~= "" then
        vim.cmd("silent! mksession! " .. vim.fn.fnameescape(get_session_file()))
        break
      end
    end
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  nested = true,
  callback = function()
    if vim.fn.argc() == 0 and not vim.g.started_with_stdin then
      local sfile = get_session_file()
      if vim.fn.filereadable(sfile) == 1 then
        vim.cmd("silent! source " .. vim.fn.fnameescape(sfile))
      end
    end
  end,
})

-- 9. Indent guides (vertical dashed lines) + active block scope line highlight ({}, if/fi, do/done)
vim.opt.list = true
vim.opt.listchars = { tab = "┆ ", trail = "·", nbsp = "␣" }

local scope_ns = vim.api.nvim_create_namespace("ActiveScopeGuide")
vim.api.nvim_set_hl(0, "IndentGuideDim", { ctermfg = 239 })
vim.api.nvim_set_hl(0, "IndentGuideActive", { ctermfg = 173 })

local function update_indent_guides()
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype ~= "" then return end
  vim.api.nvim_buf_clear_namespace(bufnr, scope_ns, 0, -1)

  local total = vim.api.nvim_buf_line_count(bufnr)
  local cur_line = vim.api.nvim_win_get_cursor(0)[1]
  local win_top = math.max(1, vim.fn.line("w0") - 50)
  local win_bot = math.min(total, vim.fn.line("w$") + 50)
  local sw = vim.bo[bufnr].shiftwidth > 0 and vim.bo[bufnr].shiftwidth or 4

  local cur_indent = vim.fn.indent(cur_line)
  local cur_text = vim.api.nvim_buf_get_lines(bufnr, cur_line - 1, cur_line, false)[1] or ""
  local target_indent = cur_indent
  local is_html_open = cur_text:match("^%s*<[a-zA-Z0-9_-]+[^>]*>%s*$") and not cur_text:match("/>%s*$") and not cur_text:match("</")
  if cur_text:match("{%s*$") or cur_text:match("^%s*if%s") or cur_text:match("^%s*while%s") or cur_text:match("^%s*for%s") or cur_text:match("^%s*case%s") or is_html_open then
    target_indent = cur_indent + sw
  end

  local block_start, block_end = cur_line, cur_line
  if target_indent >= sw then
    local guide_col = target_indent - sw
    for l = cur_line - 1, math.max(1, cur_line - 300), -1 do
      local txt = vim.api.nvim_buf_get_lines(bufnr, l - 1, l, false)[1] or ""
      if txt:match("%S") then
        local ind = vim.fn.indent(l)
        if ind < target_indent then
          block_start = l
          break
        end
        block_start = l
      end
    end
    for l = cur_line + 1, math.min(total, cur_line + 300) do
      local txt = vim.api.nvim_buf_get_lines(bufnr, l - 1, l, false)[1] or ""
      if txt:match("%S") then
        local ind = vim.fn.indent(l)
        if ind < target_indent then
          block_end = l
          break
        end
        block_end = l
      end
    end

    for l = win_top, win_bot do
      local txt = vim.api.nvim_buf_get_lines(bufnr, l - 1, l, false)[1] or ""
      local ind = txt:match("%S") and vim.fn.indent(l) or target_indent
      for col = 0, ind - sw, sw do
        local is_active = (col == guide_col and l >= block_start and l <= block_end)
        pcall(vim.api.nvim_buf_set_extmark, bufnr, scope_ns, l - 1, 0, {
          virt_text = { { "┆", is_active and "IndentGuideActive" or "IndentGuideDim" } },
          virt_text_win_col = col,
          hl_mode = "combine",
        })
      end
    end
  end
end

vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufEnter", "TextChanged", "TextChangedI" }, {
  callback = update_indent_guides,
})
LUA_EOF2
EOF
python3 -c '
s = open("install_nvim_legacy.sh").read()
idx = s.find("LUA_EOF2\nEOF\n")
if idx != -1:
    open("install_nvim_legacy.sh", "w").write(s[:idx + len("LUA_EOF2\nEOF\n")])
'

cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF3A' >> "$HOME/.config/nvim/init.lua"
-- 10. Smart HTML/JS/CSS embedded block formatter (Visual + Space+f, or :FormatBlock)
local py_formatter = [[
import sys, re

void_tags = {'area','base','br','col','embed','hr','img','input','link','meta','param','source','track','wbr'}
heredoc_markers = {'EOF', 'HTML', 'WEB', 'EOT', 'END'}
raw_text = sys.stdin.read()
lines = raw_text.splitlines()
if not lines:
    sys.exit(0)

first_non_empty = ""
base_indent = 0
for l in lines:
    st = l.strip()
    if st:
        first_non_empty = st
        base_indent = len(l) - len(l.lstrip(' '))
        break

starts_as_html = first_non_empty.startswith('<')
in_heredoc = starts_as_html
in_script_or_style = False
in_sq_block = False
sq_orig_base = 0
sq_target_base = 0
prev_bslash = False

bash_lvl = 0
html_lvl = 0
brace_lvl = 0
out = []
tag_re = re.compile(r'<(/?)([a-zA-Z0-9_-]+)([^>]*)>')

for raw in lines:
    s = raw.strip()
    if not s:
        out.append("")
        continue

    if not in_heredoc and not in_sq_block and re.search(r'<<-?\s*[\x27\"]?(EOF|HTML|WEB|EOT|END)[\x27\"]?', s):
        if re.match(r'^(}|(fi|done|esac|else|elif)\b)', s):
            bash_lvl = max(0, bash_lvl - 1)
        out.append(' ' * (base_indent + bash_lvl * 4) + s)
        in_heredoc = True
        html_lvl = 0
        in_script_or_style = False
        brace_lvl = 0
        prev_bslash = False
        continue

    if in_heredoc and s in heredoc_markers:
        out.append(s)
        in_heredoc = False
        html_lvl = 0
        in_script_or_style = False
        brace_lvl = 0
        continue

    if in_heredoc:
        heredoc_base = base_indent if starts_as_html else (base_indent + bash_lvl * 4)
        low = s.lower()
        if low.startswith('</script') or low.startswith('</style'):
            in_script_or_style = False
            brace_lvl = 0
            html_lvl = max(0, html_lvl - 1)
            out.append(' ' * (heredoc_base + html_lvl * 4) + s)
            continue

        if in_script_or_style:
            leading_close = len(re.match(r'^[}\])]+', s).group(0)) if re.match(r'^[}\])]+', s) else 0
            cur_brace = max(0, brace_lvl - leading_close)
            out.append(' ' * (heredoc_base + html_lvl * 4 + cur_brace * 4) + s)
            clean_js = re.sub(r'//.*$', '', re.sub(r'([\x27\"]).*?\1', '', s))
            opens = clean_js.count('{') + clean_js.count('[')
            closes = clean_js.count('}') + clean_js.count(']')
            brace_lvl = max(0, brace_lvl + opens - closes)
            continue

        leading_closes = 0
        tmp = s
        while True:
            m = re.match(r'^</([a-zA-Z0-9_-]+)\s*>', tmp)
            if m and m.group(1).lower() not in void_tags:
                leading_closes += 1
                tmp = tmp[m.end():].lstrip()
            else:
                break

        cur_indent = max(0, html_lvl - leading_closes)
        out.append(' ' * (heredoc_base + cur_indent * 4) + s)

        net_delta = 0
        for m in tag_re.finditer(s):
            is_close, tag_name, attrs = m.group(1) == '/', m.group(2).lower(), m.group(3)
            is_self = attrs.rstrip().endswith('/') or (tag_name in void_tags)
            if not is_self:
                net_delta += (-1 if is_close else 1)

        html_lvl = max(0, html_lvl + net_delta)
        if (low.startswith('<script') or low.startswith('<style')) and '</script>' not in low and '</style>' not in low:
            in_script_or_style = True
            brace_lvl = 0
        continue

    if in_sq_block:
        orig_ind = len(raw) - len(raw.lstrip(' '))
        rel_shift = max(0, orig_ind - sq_orig_base)
        out.append(' ' * (sq_target_base + rel_shift) + s)
        if s.count("'") % 2 == 1:
            in_sq_block = False
        continue

    clean_sh = re.sub(r'(^|\s+)#.*$', '', s).strip()
    if not prev_bslash and re.match(r'^(}|(fi|done|esac|else|elif)\b)', clean_sh):
        bash_lvl = max(0, bash_lvl - 1)

    cur_bash_indent = base_indent + bash_lvl * 4 + (4 if prev_bslash else 0)
    out.append(' ' * cur_bash_indent + s)

    no_escaped_sq = s.replace("\\'", "")
    if no_escaped_sq.count("'") % 2 == 1:
        in_sq_block = True
        sq_orig_base = len(raw) - len(raw.lstrip(' '))
        sq_target_base = cur_bash_indent
        prev_bslash = False
        continue

    if not prev_bslash:
        if clean_sh.endswith('{') or re.search(r'(^|;|\s)(then|do)$', clean_sh) or re.match(r'^case\b.*\bin$', clean_sh) or re.match(r'^(else|elif)\b', clean_sh):
            bash_lvl += 1

    prev_bslash = clean_sh.endswith('\\')

sys.stdout.write('\n'.join(out) + '\n')
]]

vim.api.nvim_create_user_command("FormatBlock", function(opts)
  local l1, l2 = opts.line1, opts.line2
  local lines = vim.api.nvim_buf_get_lines(0, l1 - 1, l2, false)
  local formatted = vim.fn.systemlist({ "python3", "-c", py_formatter }, lines)
  if vim.v.shell_error == 0 and #formatted == #lines then
    vim.api.nvim_buf_set_lines(0, l1 - 1, l2, false, formatted)
    print(string.format("[FormatBlock] Formatted lines %d-%d", l1, l2))
  else
    vim.api.nvim_echo({ { "[FormatBlock] Failed to format selection", "ErrorMsg" } }, false, {})
  end
end, { range = true })

vim.keymap.set("x", "<leader>f", ":FormatBlock<cr>", { desc = "Format selected HTML/JS/CSS block" })
LUA_EOF3A
EOF
python3 -c '
s = open("install_nvim_legacy.sh").read()
idx = s.find("LUA_EOF3A\nEOF\n")
if idx != -1:
    open("install_nvim_legacy.sh", "w").write(s[:idx + len("LUA_EOF3A\nEOF\n")])
'

cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF3B1' >> "$HOME/.config/nvim/init.lua"
-- 11. Classic Taglist-style left sidebar outline (Space+o)
local outline_buf = nil
local outline_win = nil
local outline_entries = {}
local target_code_win = nil

local sym_kind_map = {
  [5] = "struct", [6] = "fn", [7] = "var", [8] = "field",
  [9] = "ctor", [10] = "enum", [12] = "fn", [13] = "var",
  [14] = "const", [22] = "enum", [23] = "struct", [25] = "macro",
}

local function render_outline_sidebar(entries, title)
  if not outline_buf or not vim.api.nvim_buf_is_valid(outline_buf) then
    outline_buf = vim.api.nvim_create_buf(false, true)
    vim.bo[outline_buf].buftype = "nofile"
    vim.bo[outline_buf].bufhidden = "hide"
    vim.bo[outline_buf].swapfile = false
    vim.bo[outline_buf].filetype = "outline_sidebar"
    vim.api.nvim_set_hl(0, "OutlineMacro", { ctermfg = 176, bold = true })
    vim.api.nvim_set_hl(0, "OutlineVar", { ctermfg = 150 })
    vim.api.nvim_set_hl(0, "OutlineStruct", { ctermfg = 80, bold = true })
    vim.api.nvim_set_hl(0, "OutlineFn", { ctermfg = 229, bold = true })
    vim.api.nvim_set_hl(0, "OutlineTitle", { ctermfg = 214, bold = true })
    vim.api.nvim_buf_call(outline_buf, function()
      vim.cmd([[
        syntax match OutlineTitle /^ \[.*\]$/
        syntax match OutlineMacro /^\s*\[macro\].*$/
        syntax match OutlineVar /^\s*\[var\].*$/
        syntax match OutlineVar /^\s*\[const\].*$/
        syntax match OutlineStruct /^\s*\[struct\].*$/
        syntax match OutlineStruct /^\s*\[enum\].*$/
        syntax match OutlineFn /^\s*\[fn\].*$/
      ]])
    end)

    local jump_to_sym = function(keep_focus)
      local row = vim.api.nvim_win_get_cursor(0)[1]
      local item = outline_entries[row]
      if item and target_code_win and vim.api.nvim_win_is_valid(target_code_win) then
        vim.api.nvim_win_set_cursor(target_code_win, { item.lnum, 0 })
        if not keep_focus then
          vim.api.nvim_set_current_win(target_code_win)
          vim.cmd("normal! zz")
        else
          vim.api.nvim_win_call(target_code_win, function() vim.cmd("normal! zz") end)
        end
      end
    end

    vim.keymap.set("n", "<CR>", function() jump_to_sym(false) end, { buffer = outline_buf, silent = true })
    vim.keymap.set("n", "o", function() jump_to_sym(false) end, { buffer = outline_buf, silent = true })
    vim.keymap.set("n", "<Space>", function() jump_to_sym(true) end, { buffer = outline_buf, silent = true })
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = outline_buf, silent = true })
  end

  local display_lines = { " [" .. title .. "]", string.rep("-", 30) }
  local padded_entries = { nil, nil }
  for _, e in ipairs(entries) do
    table.insert(display_lines, e.label)
    table.insert(padded_entries, e)
  end
  outline_entries = padded_entries

  vim.bo[outline_buf].modifiable = true
  vim.api.nvim_buf_set_lines(outline_buf, 0, -1, false, display_lines)
  vim.bo[outline_buf].modifiable = false

  if not outline_win or not vim.api.nvim_win_is_valid(outline_win) then
    vim.cmd("topleft 32vsplit")
    outline_win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(outline_win, outline_buf)
    vim.wo[outline_win].number = false
    vim.wo[outline_win].relativenumber = false
    vim.wo[outline_win].wrap = false
    vim.wo[outline_win].cursorline = true
    vim.wo[outline_win].winfixwidth = true
  else
    vim.api.nvim_set_current_win(outline_win)
  end
end

local function flatten_lsp_symbols(syms, depth, out, seen_lines)
  for _, s in ipairs(syms or {}) do
    local range = s.selectionRange or s.range or (s.location and s.location.range)
    if range then
      local lnum = range.start.line + 1
      local kind = sym_kind_map[s.kind] or "var"
      local indent = string.rep("  ", depth)
      table.insert(out, { lnum = lnum, label = string.format("%s[%s] %s", indent, kind, s.name) })
      if depth == 0 then seen_lines[lnum] = true end
    end
    if s.children then flatten_lsp_symbols(s.children, depth + 1, out, seen_lines) end
  end
end
LUA_EOF3B1
EOF
cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF3B2' >> "\$HOME/.config/nvim/init.lua"
local function collect_c_symbols(bufnr, out, seen_lines)
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local brace_depth = 0
  local in_block_comment = false
  local pending_anon_tag = nil
  local skip_kw = { ["if"]=1, ["while"]=1, ["for"]=1, ["switch"]=1, ["return"]=1, ["sizeof"]=1, ["typeof"]=1, ["defined"]=1, ["__attribute__"]=1 }

  for lnum, raw_line in ipairs(lines) do
    local buf = {}
    local i, len = 1, #raw_line
    while i <= len do
      if in_block_comment then
        local close_idx = raw_line:find("%*/", i)
        if close_idx then in_block_comment = false; i = close_idx + 2 else break end
      else
        local line_cmt = raw_line:find("//", i, true)
        local blk_cmt = raw_line:find("/%*", i)
        if line_cmt and (not blk_cmt or line_cmt < blk_cmt) then
          table.insert(buf, raw_line:sub(i, line_cmt - 1)); break
        elseif blk_cmt then
          table.insert(buf, raw_line:sub(i, blk_cmt - 1)); in_block_comment = true; i = blk_cmt + 2
        else
          table.insert(buf, raw_line:sub(i)); break
        end
      end
    end
    local no_str = table.concat(buf, " "):gsub([["([^"\]|\.)*"]], '""'):gsub([['([^'\]|\.)*']], "''")

    local mac = no_str:match("^%s*#%s*define%s+([a-zA-Z_][a-zA-Z0-9_]*)")
    if mac and not seen_lines[lnum] then
      table.insert(out, { lnum = lnum, label = "[macro] " .. mac })
      seen_lines[lnum] = true
    end

    if brace_depth == 0 and not seen_lines[lnum] then
      local tag_type, tag_name = no_str:match("^%s*typedef%s+(struct|enum|union)%s+([a-zA-Z_][a-zA-Z0-9_]*)")
      if not tag_type then tag_type, tag_name = no_str:match("^%s*(struct|enum|union)%s+([a-zA-Z_][a-zA-Z0-9_]*)%s*{?") end
      if tag_type and tag_name then
        table.insert(out, { lnum = lnum, label = "[" .. tag_type .. "] " .. tag_name })
        seen_lines[lnum] = true
      elseif no_str:match("^%s*typedef%s+struct%s*{") then pending_anon_tag = "struct"
      elseif no_str:match("^%s*typedef%s+enum%s*{") then pending_anon_tag = "enum"
      elseif no_str:match("^%s*typedef%s+union%s*{") then pending_anon_tag = "union"
      end

      if not seen_lines[lnum] and not no_str:match("^%s*#") and not no_str:match("^%s*typedef") and not no_str:match("=") then
        local scrubbed = no_str:gsub("__attribute__%s*%b()", " ")
        local before_paren = scrubbed:match("^%s*([a-zA-Z_][%w%s%*_]+)%s*%(")
        local fn_name = nil
        if before_paren then
          if before_paren:match("%S+%s+%*?%s*[a-zA-Z_][a-zA-Z0-9_]*%s*$") then
            fn_name = before_paren:match("([a-zA-Z_][a-zA-Z0-9_]*)%s*$")
          elseif before_paren:match("^%s*[a-zA-Z_][a-zA-Z0-9_]*%s*$") and lnum > 1 then
            local prev = (lines[lnum - 1] or ""):gsub([[//.*$]], ""):gsub([[/\*.-%*/]], "")
            if prev:match("^%s*[a-zA-Z_][%w%s%*_]+%s*$") and not prev:match(";%s*$") and not prev:match("^%s*#") then
              fn_name = before_paren:match("([a-zA-Z_][a-zA-Z0-9_]*)")
            end
          end
        end
        if fn_name and not skip_kw[fn_name] then
          table.insert(out, { lnum = lnum, label = "[fn] " .. fn_name .. "()" })
          seen_lines[lnum] = true
        end
      end

      if not seen_lines[lnum] and not no_str:match("^%s*#") and not no_str:match("^%s*typedef") then
        local lhs = no_str:gsub([[=.*$]], "")
        if (no_str:match([[;%s*$]]) or no_str:match("=%s*{")) and not lhs:match("%(") then
          local gvar = lhs:gsub("%b[]", ""):gsub([[;%s*$]], ""):match("([a-zA-Z_][a-zA-Z0-9_]*)%s*$")
          if gvar and gvar ~= "struct" and gvar ~= "enum" and gvar ~= "union" and not skip_kw[gvar] then
            table.insert(out, { lnum = lnum, label = "[var] " .. gvar })
            seen_lines[lnum] = true
          end
        end
      end
    end

    for ch in no_str:gmatch("[{}]") do
      if ch == "{" then brace_depth = brace_depth + 1
      elseif ch == "}" and brace_depth > 0 then
        brace_depth = brace_depth - 1
        if brace_depth == 0 and pending_anon_tag and not seen_lines[lnum] then
          local alias = no_str:match("}%s*([a-zA-Z_][a-zA-Z0-9_]*)%s*;")
          if alias then
            table.insert(out, { lnum = lnum, label = "[" .. pending_anon_tag .. "] " .. alias })
            seen_lines[lnum] = true
          end
          pending_anon_tag = nil
        end
      end
    end
  end
end

vim.keymap.set("n", "<leader>o", function()
  if outline_win and vim.api.nvim_win_is_valid(outline_win) then
    vim.api.nvim_win_close(outline_win, true)
    outline_win = nil
    return
  end

  target_code_win = vim.api.nvim_get_current_win()
  local bufnr = vim.api.nvim_get_current_buf()
  local fname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t")
  local ft = vim.bo[bufnr].filetype

  local clients = vim.lsp.get_clients({ bufnr = bufnr })
  if #clients > 0 then
    vim.lsp.buf_request(bufnr, "textDocument/documentSymbol", {
      textDocument = vim.lsp.util.make_text_document_params(bufnr),
    }, function(err, result)
      local entries, seen_lines = {}, {}
      if not err and result then flatten_lsp_symbols(result, 0, entries, seen_lines) end
      collect_c_symbols(bufnr, entries, seen_lines)
      if #entries == 0 then print("[Taglist] No symbols found.") return end
      table.sort(entries, function(a, b) return a.lnum < b.lnum end)
      render_outline_sidebar(entries, fname)
    end)
    return
  end

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local entries, seen_lines = {}, {}
  if ft == "c" or ft == "cpp" or ft == "objc" or ft == "objcpp" then
    collect_c_symbols(bufnr, entries, seen_lines)
  elseif ft == "markdown" then
    local in_fence = false
    for lnum, line in ipairs(lines) do
      if line:match("^%s*```") or line:match("^%s*~~~") then in_fence = not in_fence
      elseif not in_fence then
        local hashes, title = line:match("^(#+)%s+(.+)$")
        if hashes and #hashes <= 6 then table.insert(entries, { lnum = lnum, label = string.rep("  ", #hashes - 1) .. hashes .. " " .. title }) end
      end
    end
  else
    local in_heredoc = false
    for lnum, line in ipairs(lines) do
      if line:match("<<%-?%s*['\"]?EOF['\"]?") then in_heredoc = true
      elseif line:match("^%s*EOF%s*$") then in_heredoc = false end
      local sh_fn = (not in_heredoc) and (line:match("^%s*function%s+([a-zA-Z_][a-zA-Z0-9_]*)") or line:match("^%s*([a-zA-Z_][a-zA-Z0-9_]*)%s*%(%s*%)%s*{?"))
      local js_fn = line:match("^%s*async%s+function%s+([a-zA-Z_][a-zA-Z0-9_]*)") or line:match("^%s*function%s+([a-zA-Z_][a-zA-Z0-9_]*)%s*%(")
      local sym = sh_fn or js_fn
      if not seen_lines[lnum] and sym and sym ~= "if" and sym ~= "while" and sym ~= "for" and sym ~= "switch" and sym ~= "catch" then
        table.insert(entries, { lnum = lnum, label = "[fn] " .. sym .. "()" })
      elseif not in_heredoc then
        local sh_var = line:match("^%s*export%s+([a-zA-Z_][a-zA-Z0-9_]*)=") or line:match("^([a-zA-Z_][a-zA-Z0-9_]*)=")
        if sh_var then table.insert(entries, { lnum = lnum, label = "[var] " .. sh_var }) end
      else
        local js_var = line:match("^%s*const%s+([a-zA-Z_][a-zA-Z0-9_]*)") or line:match("^%s*let%s+([a-zA-Z_][a-zA-Z0-9_]*)") or line:match("^%s*var%s+([a-zA-Z_][a-zA-Z0-9_]*)")
        if js_var then table.insert(entries, { lnum = lnum, label = "[var] " .. js_var }) end
      end
    end
  end

  if #entries == 0 then print("[Taglist] No symbols found.") return end
  table.sort(entries, function(a, b) return a.lnum < b.lnum end)
  render_outline_sidebar(entries, fname)
end, { desc = "Toggle Left Taglist Sidebar" })
LUA_EOF3B2
EOF

cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF4A' >> "$HOME/.config/nvim/init.lua"
-- 12. Identify true Shell scripts by skipping leading comments & checking first code line for Shebang
_G._sh_files_cache = nil
local non_code_glob = "!*.{log,txt,md,csv,json,xml,yaml,yml,bak,bak*,orig,swp,tmp,out}"
local type_map = { sh = "sh", bash = "sh", zsh = "sh", cpp = "cpp", c = "c", python = "py", lua = "lua", rust = "rust", go = "go" }

local function get_sh_files(force_refresh)
  if _G._sh_files_cache and not force_refresh then return _G._sh_files_cache end
  local files, seen = {}, {}
  local sb_files = vim.fn.systemlist({ "rg", "-l", "-g", non_code_glob, [=[^#!\s*/.*\b(sh|bash|zsh|ash|dash)\b]=] })
  if vim.v.shell_error == 0 then
    for _, f in ipairs(sb_files) do
      if f ~= "" and not seen[f] then
        local fd = io.open(f, "r")
        if fd then
          while true do
            local line = fd:read("*l")
            if not line then break end
            if line:match("^%s*$") then
              -- skip blank line
            elseif line:match("^%s*#!") then
              if line:match("^%s*#!%s*/.*%f[%w](sh|bash|zsh|ash|dash)%f[%W]") or line:match("^%s*#!%s*/.*sh") then
                seen[f] = true
                table.insert(files, f)
              end
              break
            elseif line:match("^%s*#") then
              -- skip ordinary leading comment line
            else
              break
            end
          end
          fd:close()
        end
      end
    end
  end
  local ext_files = vim.fn.systemlist({ "rg", "--files", "-t", "sh" })
  if vim.v.shell_error == 0 then
    for _, f in ipairs(ext_files) do
      if f ~= "" and not seen[f] then seen[f] = true; table.insert(files, f) end
    end
  end
  _G._sh_files_cache = files
  return files
end

vim.api.nvim_create_user_command("RefreshShFiles", function()
  local files = get_sh_files(true)
  vim.notify("Indexed " .. #files .. " shell scripts (by shebang & .sh)", vim.log.levels.INFO)
end, { desc = "Refresh cached list of shell scripts" })

local function search_def_rg()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  local bft = vim.bo.filetype
  local rg_type = type_map[bft]
  local is_sh = (bft == "sh" or bft == "bash" or bft == "zsh" or rg_type == "sh")
  local pattern = [[\b]] .. word .. [[\b]]
  if is_sh then
    pattern = [=[^[[:space:]]*(export[[:space:]]+|local[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+(-[a-zA-Z]+[[:space:]]+)?)?]=] .. word .. [=[[[:space:]]*=|^[[:space:]]*function[[:space:]]+]=] .. word .. [[\b|^[[:space:]]*]=] .. word .. [=[[[:space:]]*\([[:space:]]*\)]=]
  end
  vim.api.nvim_echo({ { "[Searching...] ", "Comment" } }, false, {})
  local cmd = { "rg", "--vimgrep", "--hidden", "--no-ignore", "--max-filesize", "1M", "--smart-case", "-g", "!**/{.git,.svn,node_modules,target,__pycache__}/**", "-g", non_code_glob }
  local use_sh_list = false
  if is_sh and #get_sh_files(false) > 0 then use_sh_list = true
  elseif rg_type == "c" or rg_type == "cpp" then table.insert(cmd, "-g"); table.insert(cmd, "*.{c,h,cpp,hpp,cc,hh}") elseif rg_type then table.insert(cmd, "-t"); table.insert(cmd, rg_type) end
  table.insert(cmd, pattern)
  if use_sh_list then vim.list_extend(cmd, get_sh_files(false)) end

  local out = vim.fn.systemlist(cmd)
  while vim.fn.getchar(0) ~= 0 do end
  if (vim.v.shell_error ~= 0 or #out == 0) and not is_sh then
    local root = nil
    for _, rel in ipairs({ "..", "../..", "../../.." }) do
      if vim.fn.isdirectory(rel .. "/include") == 1 or vim.fn.filereadable(rel .. "/Makefile") == 1 or vim.fn.filereadable(rel .. "/CMakeLists.txt") == 1 or vim.fn.isdirectory(rel .. "/.git") == 1 then
        root = rel
        break
      end
    end
    if not root and vim.fn.isdirectory("..") == 1 then root = ".." end
    if root then
      local cmd_up = vim.deepcopy(cmd)
      table.insert(cmd_up, root)
      out = vim.fn.systemlist(cmd_up)
    end
  end
  local filtered = {}
  for _, line in ipairs(out) do
    local text = line:match("^[^:]+:%d+:%d+:(.*)$") or line
    if not text:match("^%s*#") then table.insert(filtered, line) end
  end
  if vim.v.shell_error ~= 0 or #filtered == 0 then
    vim.notify("No definition found for: " .. word, vim.log.levels.WARN); return
  end
  vim.fn.setqflist({}, " ", { title = "Definition of " .. word, lines = filtered })
  if #filtered == 1 then vim.cmd("cc 1") else vim.cmd("copen") end
end

vim.keymap.set("n", "gd", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/definition" }) > 0 then vim.lsp.buf.definition()
  else search_def_rg() end
end, { desc = "Smart Go to Definition" })

vim.keymap.set("n", "<leader>d", function()
  local ft = vim.bo.filetype ~= "" and vim.bo.filetype or "all"
  local raw_input = vim.trim(vim.fn.input("Jump to Def [" .. ft .. "]: ") or "")
  if raw_input == "" then return end
  local parts = {}
  for part in raw_input:gmatch("%S+") do table.insert(parts, vim.fn.escape(part, [[\\.^$*+?()[]{}|]])) end
  local sym_pat = table.concat(parts, "[[:alnum:]_]*")
  local bft = vim.bo.filetype
  local rg_type = type_map[bft]
  local is_sh = (bft == "sh" or bft == "bash" or bft == "zsh" or rg_type == "sh")
  local pattern = [=[\b[[:alnum:]_]*]=] .. sym_pat .. [=[[[:alnum:]_]*\b]=]
  if is_sh then
    pattern = [=[^[[:space:]]*(export[[:space:]]+|local[[:space:]]+|readonly[[:space:]]+|declare[[:space:]]+(-[a-zA-Z]+[[:space:]]+)?)?[[:alnum:]_]*]=] .. sym_pat .. [=[[[:alnum:]_]*[[:space:]]*=|^[[:space:]]*function[[:space:]]+[[:alnum:]_]*]=] .. sym_pat .. [=[[[:alnum:]_]*\b|^[[:space:]]*[[:alnum:]_]*]=] .. sym_pat .. [=[[[:alnum:]_]*[[:space:]]*\([[:space:]]*\)]=]
  end
  vim.api.nvim_echo({ { "[Searching...] ", "Comment" } }, false, {})
  local cmd = { "rg", "--vimgrep", "--hidden", "--no-ignore", "--max-filesize", "1M", "--smart-case", "-g", "!**/{.git,.svn,node_modules,target,__pycache__}/**", "-g", non_code_glob }
  local use_sh_list = false
  if is_sh and #get_sh_files(false) > 0 then use_sh_list = true
  elseif rg_type then table.insert(cmd, "-t"); table.insert(cmd, rg_type) end
  table.insert(cmd, pattern)
  if use_sh_list then vim.list_extend(cmd, get_sh_files(false)) end

  local out = vim.fn.systemlist(cmd)
  while vim.fn.getchar(0) ~= 0 do end
  local filtered = {}
  for _, line in ipairs(out) do
    local text = line:match("^[^:]+:%d+:%d+:(.*)$") or line
    if not text:match("^%s*#") then table.insert(filtered, line) end
  end
  if vim.v.shell_error ~= 0 or #filtered == 0 then
    vim.notify("No definition found for: " .. raw_input, vim.log.levels.WARN); return
  end
  vim.fn.setqflist({}, " ", { title = "Definition of " .. raw_input, lines = filtered })
  if #filtered == 1 then vim.cmd("cc 1") else vim.cmd("copen") end
end, { desc = "Prompt symbol name and jump to definition" })
LUA_EOF4A
EOF
cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF4B1' >> "$HOME/.config/nvim/init.lua"
-- 13. Smart References (gr, excludes definitions) & Same-Filetype Live Grep (<leader>g)
local function search_refs_rg()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  local bft = vim.bo.filetype
  local rg_type = type_map[bft]
  local is_sh = (bft == "sh" or bft == "bash" or bft == "zsh" or rg_type == "sh")
  vim.api.nvim_echo({ { "[Searching...] ", "Comment" } }, false, {})
  local cmd = { "rg", "--vimgrep", "--hidden", "--no-ignore", "--max-filesize", "1M", "--smart-case", "-g", "!**/{.git,.svn,node_modules,target,__pycache__}/**", "-g", non_code_glob }
  local use_sh_list = false
  if is_sh and #get_sh_files(false) > 0 then use_sh_list = true
  elseif rg_type then table.insert(cmd, "-t"); table.insert(cmd, rg_type) end
  table.insert(cmd, [[\b]] .. word .. [[\b]])
  if use_sh_list then vim.list_extend(cmd, get_sh_files(false)) end

  local out = vim.fn.systemlist(cmd)
  while vim.fn.getchar(0) ~= 0 do end
  if vim.v.shell_error ~= 0 or #out == 0 then
    vim.notify("No usages found for: " .. word, vim.log.levels.WARN); return
  end
  local filtered = {}
  for _, line in ipairs(out) do
    local text = line:match("^[^:]+:%d+:%d+:(.*)$") or line
    local is_def = false
    if is_sh then
      if text:match("^%s*#")
          or text:match("^%s*export%s+" .. word .. "%s*=")
          or text:match("^%s*export%s+%-[a-zA-Z]*f[a-zA-Z]*%s+" .. word .. "%f[%W]")
          or text:match("^%s*local%s+" .. word .. "%s*=")
          or text:match("^%s*readonly%s+" .. word .. "%s*=")
          or text:match("^%s*declare%s+[^=]*%s+" .. word .. "%s*=")
          or text:match("^%s*" .. word .. "%s*=")
          or text:match("^%s*function%s+" .. word .. "%f[%W]")
          or text:match("^%s*" .. word .. "%s*%(%s*%)") then
        is_def = true
      end
    end
    if not is_def then table.insert(filtered, line) end
  end
  if #filtered == 0 then
    vim.notify("No non-definition usages found for: " .. word, vim.log.levels.WARN); return
  end
  vim.fn.setqflist({}, " ", { title = "Usages of " .. word .. " (no defs)", lines = filtered })
  if #filtered == 1 then vim.cmd("cc 1") else vim.cmd("copen") end
end

vim.keymap.set("n", "gr", function()
  if #vim.lsp.get_clients({ bufnr = 0, method = "textDocument/references" }) > 0 then
    vim.lsp.buf.references({ includeDeclaration = false })
  else
    search_refs_rg()
  end
end, { desc = "Smart Go to References (exclude definition)" })

vim.keymap.set("n", "<leader>g", function()
  local bft = vim.bo.filetype
  local rg_type = type_map[bft]
  local is_sh = (bft == "sh" or bft == "bash" or bft == "zsh" or rg_type == "sh")
  local q = vim.fn.input("Grep [" .. (rg_type or "all") .. "]: ")
  if q == "" then return end
  vim.api.nvim_echo({ { "[Searching...] ", "Comment" } }, false, {})
  local cmd = { "rg", "--vimgrep", "--hidden", "--no-ignore", "--max-filesize", "1M", "--smart-case", "-g", "!**/{.git,.svn,node_modules,target,__pycache__}/**", "-g", non_code_glob }
  local use_sh_list = false
  if is_sh and #get_sh_files(false) > 0 then use_sh_list = true
  elseif rg_type then table.insert(cmd, "-t"); table.insert(cmd, rg_type) end
  table.insert(cmd, q)
  if use_sh_list then vim.list_extend(cmd, get_sh_files(false)) end
  local out = vim.fn.systemlist(cmd)
  while vim.fn.getchar(0) ~= 0 do end
  if vim.v.shell_error ~= 0 or #out == 0 then
    vim.notify("No matches for: " .. q, vim.log.levels.WARN); return
  end
  vim.fn.setqflist({}, " ", { title = "Grep: " .. q, lines = out })
  vim.cmd("copen")
end, { desc = "Live grep same filetype" })

-- 14. In-place Global (*) & Function-Scoped (gl) Symbol Highlighting
vim.opt.hlsearch = true
_G._user_hl_match_id = nil

local function clear_symbol_hl()
  if _G._user_hl_match_id then
    pcall(vim.fn.matchdelete, _G._user_hl_match_id)
    _G._user_hl_match_id = nil
  end
  vim.cmd("nohlsearch")
  pcall(vim.lsp.buf.clear_references)
end

local function apply_symbol_hl(pat)
  clear_symbol_hl()
  vim.fn.setreg("/", pat)
  _G._user_hl_match_id = vim.fn.matchadd("Search", pat)
  vim.schedule(function() vim.opt.hlsearch = true; vim.v.hlsearch = 1 end)
end

vim.keymap.set("n", "*", function()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  apply_symbol_hl("\\<" .. vim.fn.escape(word, "\\/") .. "\\>")
end, { desc = "Highlight word under cursor in-place" })

vim.keymap.set("n", "gl", function()
  local word = vim.fn.expand("<cword>")
  if word == "" then return end
  local cur_line = vim.api.nvim_win_get_cursor(0)[1]
  local total_lines = vim.api.nvim_buf_line_count(0)
  local start_line, end_line = 1, total_lines
  for l = cur_line, 1, -1 do
    local text = vim.api.nvim_buf_get_lines(0, l - 1, l, false)[1] or ""
    if text:match("^%s*function%s+[%w_]+") or text:match("^%s*[%w_]+%s*%(%s*%)%s*{?") then start_line = l; break end
  end
  if start_line > 1 then
    for l = start_line + 1, total_lines do
      local text = vim.api.nvim_buf_get_lines(0, l - 1, l, false)[1] or ""
      if text:match("^%s*}%s*$") then end_line = l; break end
    end
  end
  local pat = string.format("\\%%>%dl\\%%<%dl\\<%s\\>", math.max(0, start_line - 1), end_line + 1, vim.fn.escape(word, "\\/"))
  apply_symbol_hl(pat)
end, { desc = "Highlight symbol in local function scope" })

vim.keymap.set("n", "<Esc>", function()
    vim.cmd("nohlsearch")
    for _, m in ipairs(vim.fn.getmatches()) do
        if m.group == "Search" or m.group == "IncSearch" or m.group == "SymbolHighlight" then
            pcall(vim.fn.matchdelete, m.id)
        end
    end
end, { silent = true, desc = "Clear search and gl local highlights" })
LUA_EOF4B1
EOF
cat << 'EOF' >> install_nvim_legacy.sh

cat << 'LUA_EOF4B2' >> "$HOME/.config/nvim/init.lua"
-- 15. Bottom-anchored W11 Reload Prompt on External File Modification
vim.o.autoread = false
local uv = vim.uv or vim.loop
local last_mtime, alerted_mtime, popup_win = {}, {}, nil

local function close_disk_popup()
  if popup_win and vim.api.nvim_win_is_valid(popup_win) then pcall(vim.api.nvim_win_close, popup_win, true) end
  popup_win = nil
end

local function sync_mtime(buf)
  buf = (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
  if not vim.api.nvim_buf_is_valid(buf) then return end
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" then return end
  local st = uv.fs_stat(name)
  if st and st.mtime then
    last_mtime[buf] = st.mtime.sec * 1e9 + (st.mtime.nsec or 0)
    alerted_mtime[buf] = nil
    close_disk_popup()
  end
end

vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, { pattern = "*", callback = function(ev) sync_mtime(ev.buf) end })

local function show_bottom_w11_popup(target_buf, fname)
  if popup_win and vim.api.nvim_win_is_valid(popup_win) then return end
  local lines = {
    string.format(' W11: Warning: File "%s" has changed since editing started', fname),
    ' [L / Enter] Load File      [O / Esc] OK (Ignore) ',
  }
  local width = math.max(56, #lines[1] + 2)
  local pbuf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(pbuf, 0, -1, false, lines)
  vim.bo[pbuf].modifiable = false
  vim.bo[pbuf].bufhidden = "wipe"
  popup_win = vim.api.nvim_open_win(pbuf, true, {
    relative = "editor", width = width, height = #lines,
    row = math.max(1, vim.o.lines - 5), col = math.max(0, math.floor((vim.o.columns - width) / 2)),
    style = "minimal", border = "rounded", title = " File Changed ", title_pos = "left",
  })
  local function do_load()
    close_disk_popup()
    if vim.api.nvim_buf_is_valid(target_buf) then
      vim.api.nvim_set_current_buf(target_buf); vim.cmd("edit!"); sync_mtime(target_buf)
      vim.api.nvim_echo({ { "Loaded latest file from disk.", "MoreMsg" } }, false, {})
    end
  end
  local function do_ignore()
    close_disk_popup(); sync_mtime(target_buf)
    vim.api.nvim_echo({ { "Kept current buffer.", "Comment" } }, false, {})
  end
  local opts = { buffer = pbuf, nowait = true, silent = true }
  for _, k in ipairs({ "l", "L", "<CR>" }) do vim.keymap.set("n", k, do_load, opts) end
  for _, k in ipairs({ "o", "O", "<Esc>", "q" }) do vim.keymap.set("n", k, do_ignore, opts) end
end

if _G._disk_watch_timer then pcall(function() _G._disk_watch_timer:stop(); _G._disk_watch_timer:close() end) end
_G._disk_watch_timer = uv.new_timer()
_G._disk_watch_timer:start(500, 500, vim.schedule_wrap(function()
  if (popup_win and vim.api.nvim_win_is_valid(popup_win)) or vim.fn.mode() ~= "n" or vim.fn.getcmdwintype() ~= "" then return end
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" then return end
  local st = uv.fs_stat(name)
  if not st or not st.mtime then return end
  local cur_mt = st.mtime.sec * 1e9 + (st.mtime.nsec or 0)
  if not last_mtime[buf] then last_mtime[buf] = cur_mt; return end
  if cur_mt > last_mtime[buf] and alerted_mtime[buf] ~= cur_mt then
    alerted_mtime[buf] = cur_mt
    show_bottom_w11_popup(buf, vim.fn.fnamemodify(name, ":t"))
  end
end))

-- 16. Bash indentation, whole-buffer shfmt (<leader>f), interactive indent color (<leader>I) & VTE resume cleaner
vim.g.sh_indent_case_labels = 0
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "sh", "bash", "zsh" },
  callback = function(ev)
    vim.bo[ev.buf].shiftwidth = 4; vim.bo[ev.buf].tabstop = 4; vim.bo[ev.buf].softtabstop = 4
    vim.bo[ev.buf].expandtab = true; vim.bo[ev.buf].equalprg = ""
    if vim.fn.executable("shfmt") == 1 then
      vim.keymap.set("n", "<leader>f", function()
        local view = vim.fn.winsaveview()
        local out = vim.fn.systemlist({ "shfmt", "-i", "4", "-ci" }, vim.api.nvim_buf_get_lines(0, 0, -1, false))
        if vim.v.shell_error == 0 and #out > 0 then vim.api.nvim_buf_set_lines(0, 0, -1, false, out); vim.fn.winrestview(view)
        else vim.notify("shfmt syntax error: " .. table.concat(out, " "), vim.log.levels.ERROR) end
      end, { buffer = ev.buf, desc = "Format entire shell script with shfmt" })
    end
  end,
})

local _warm_palette = {
  { id = 173, name = "Terracotta Warm Brown" }, { id = 137, name = "Muted Amber Bronze" },
  { id = 180, name = "Soft Warm Sand" },        { id = 174, name = "Muted Coral Rose" },
  { id = 130, name = "Deep Caramel Brown" },    { id = 167, name = "Muted Brick Red" },
}
local _warm_idx = 1
vim.keymap.set("n", "<leader>I", function()
  _warm_idx = (_warm_idx % #_warm_palette) + 1
  local item = _warm_palette[_warm_idx]
  vim.api.nvim_set_hl(0, "IndentGuideActive", { ctermfg = item.id })
  vim.cmd("redraw")
  for _, p in ipairs({ vim.fn.expand("~/.config/nvim/init.lua"), "install_nvim_legacy.sh" }) do
    if vim.fn.filereadable(p) == 1 then
      local lines = vim.fn.readfile(p)
      for i, l in ipairs(lines) do
        if l:match('^vim%.api%.nvim_set_hl%(0, "IndentGuideActive", { ctermfg = %d+ }%)') then
          lines[i] = string.format('vim.api.nvim_set_hl(0, "IndentGuideActive", { ctermfg = %d })', item.id); break
        end
      end
      vim.fn.writefile(lines, p)
    end
  end
  vim.notify(string.format("Indent Guide Color [%d/%d]: %s (Saved!)", _warm_idx, #_warm_palette, item.name), vim.log.levels.INFO)
end, { desc = "Cycle warm indent guide color & save" })

pcall(vim.api.nvim_del_augroup_by_name, "nvim.progress")
vim.api.nvim_create_autocmd("VimResume", {
  callback = function()
    vim.defer_fn(function()
      if vim.fn.mode() == "n" then vim.api.nvim_input("<C-l>") else vim.cmd("silent! redraw!") end
    end, 20)
  end,
})

vim.opt.statusline = " %f %m %r  |  [Space+Space: :Find] [Space+/: :grep] [Space+e: Tree] [gd: Def] [Space+d: FuzzyDef]  %= %y  %l:%c  %p%% "
LUA_EOF4B2

# 5. Embedded HTML / JS / CSS syntax highlighting inside Bash heredocs (<< EOF)
echo "[5/5] Configuring Bash embedded HTML/JS/CSS syntax rules..."
cat << 'SH_VIM_EOF' > "$HOME/.config/nvim/after/syntax/sh.vim"
silent! syntax clear shHereDoc
silent! syntax cluster shCommandSubList remove=shHereDoc

if exists("b:current_syntax") | let s:cs = b:current_syntax | unlet b:current_syntax | endif
syntax include @EmbeddedHtml syntax/html.vim
unlet! b:current_syntax
syntax include @EmbeddedJs syntax/javascript.vim
unlet! b:current_syntax
syntax include @EmbeddedCss syntax/css.vim
if exists("s:cs") | let b:current_syntax = s:cs | else | unlet! b:current_syntax | endif

syntax region shHereDocHtml matchgroup=shRedir start=+<<-\?\s*['"]\?\(EOF\|HTML\|WEB\)['"]\?+ end=+^\s*EOF$+ end=+^\s*HTML$+ end=+^\s*WEB$+ keepend contains=@EmbeddedHtml,shEmbeddedScript,shEmbeddedStyle,shDeref,shDerefSimple
syntax region shEmbeddedScript matchgroup=htmlTag start=+<script[^>]*>+ end=+</script>+me=s-1 containedin=shHereDocHtml contains=@EmbeddedJs,shDeref,shDerefSimple
syntax region shEmbeddedStyle matchgroup=htmlTag start=+<style[^>]*>+ end=+</style>+me=s-1 containedin=shHereDocHtml contains=@EmbeddedCss,shDeref,shDerefSimple

hi def link javaScriptLineComment Comment
hi def link javaScriptComment Comment
SH_VIM_EOF

echo "=================================================="
echo " Setup Complete!"
echo " 1. Run 'source ~/.bashrc' to activate TERM=nvim-256color"
echo " 2. Launch 'nvim' to start coding!"
echo "=================================================="
EOF

chmod +x install_nvim_legacy.sh
bash -n install_nvim_legacy.sh && echo "All 4 Parts Assembled & Bash Syntax Verified!"


mkdir -p "$HOME/.config/nvim/after/syntax" "$HOME/.vim/after/syntax"
cat << 'SH_SYN_EOF' > "$HOME/.config/nvim/after/syntax/sh.vim"
" Fix Vim 7.4 syntax/sh.vim shNoQuote swallowing quotes in *"..."* & support VAR+=(...)
if exists("b:is_bash") || get(g:, "is_bash", 0)
  silent! syn clear shNoQuote
  syn match shNoQuote contained '[^ 	"'`\$()[\]{};|&<>]\+'
  syn match shVarAssign "\<[a-zA-Z_][a-zA-Z0-9_]*+=" nextgroup=shArray,shDoubleQuote,shSingleQuote,shCmdSubRegion
endif
SH_SYN_EOF
cp "$HOME/.config/nvim/after/syntax/sh.vim" "$HOME/.vim/after/syntax/sh.vim"
