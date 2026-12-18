-- Keymaps
-- Every keymap of the config, in one table per mode. Base keymaps adapted
-- from LazyVim 16.0.3 lua/lazyvim/config/keymaps.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--       ## CORE BINDINGS
--       -> groups
--       -> windows and tabs
--       -> editing
--       -> buffers
--       -> search
--       -> files and quit
--       -> lists and diagnostics
--       -> ui toggles                          [ui]
--       -> terminal
--       -> notes and tasks
--       -> special cases
--
--       ## PLUGIN BINDINGS
--       -> lsp, mason, format
--       -> symbols (outline)
--       -> debug (dap)
--       -> build (compiler)
--       -> markdown, notes (mdlinks, templates, zk)
--       -> git (snacks)
--       -> search (fzf-lua, grug-far, snacks picker)
--       -> motion (flash, tmux)
--       -> files (yazi, snacks explorer)
--       -> session (persistence)
--       -> keys (which-key)
--       -> bars (bufferline)
--       -> messages (noice)
--       -> ai (codecompanion, minuet)
--       -> docs (devdocs)
--       -> snacks (scratch, notifier, profiler)
--       -> media (ytfzf)
--       -> practice (codewars)
--
--       ## BUFFER BINDINGS
--       -> lsp_mappings
--       -> ft_mappings
--       -> gitsigns_mappings
--       -> textobject_mappings

local M = {}
local util = require("config.util")
local is_available = util.is_available
local ui = require("config.ui")
local maps = util.new_maps()

--- Assign one entry to several modes.
--- @param modes string[]
--- @param lhs string
--- @param entry table
local function map(modes, lhs, entry)
  for _, mode in ipairs(modes) do
    maps[mode][lhs] = entry
  end
end

--- Notify instead of raising when a list command fails.
--- @param cmd fun()
--- @return fun()
local function try(cmd)
  return function()
    local ok, err = pcall(cmd)
    if not ok and err then vim.notify(err, vim.log.levels.ERROR) end
  end
end

-- -------------------------------------------------------------------------
--
-- ## CORE BINDINGS ########################################################
--
-- -------------------------------------------------------------------------

-- groups ------------------------------------------------------------------
for lhs, name in pairs({
  ["<leader><tab>"] = "tabs",
  ["<leader>a"] = "ai",
  ["<leader>c"] = "code",
  ["<leader>d"] = "debug",
  ["<leader>dp"] = "profiler",
  ["<leader>f"] = "file/find",
  ["<leader>g"] = "git",
  ["<leader>gh"] = "hunks",
  ["<leader>q"] = "quit/session",
  ["<leader>s"] = "search",
  ["<leader>u"] = "ui",
  ["<leader>x"] = "diagnostics/quickfix",
  ["["] = "prev",
  ["]"] = "next",
  ["g"] = "goto",
  ["gs"] = "surround",
  ["z"] = "fold",
}) do
  map({ "n", "x" }, lhs, { desc = name })
end

-- windows and tabs --------------------------------------------------------
maps.n["<C-Up>"] = { "<cmd>resize +2<cr>", desc = "Increase Window Height" }
maps.n["<C-Down>"] = { "<cmd>resize -2<cr>", desc = "Decrease Window Height" }
maps.n["<C-Left>"] =
  { "<cmd>vertical resize -2<cr>", desc = "Decrease Window Width" }
maps.n["<C-Right>"] =
  { "<cmd>vertical resize +2<cr>", desc = "Increase Window Width" }
maps.n["<leader>-"] = { "<C-W>s", desc = "Split Window Below" }
maps.n["<leader>|"] = { "<C-W>v", desc = "Split Window Right" }
maps.n["<leader>wd"] = { "<C-W>c", desc = "Delete Window" }

maps.n["<leader><tab>l"] = { "<cmd>tablast<cr>", desc = "Last Tab" }
maps.n["<leader><tab>o"] = { "<cmd>tabonly<cr>", desc = "Close Other Tabs" }
maps.n["<leader><tab>f"] = { "<cmd>tabfirst<cr>", desc = "First Tab" }
maps.n["<leader><tab><tab>"] = { "<cmd>tabnew<cr>", desc = "New Tab" }
maps.n["<leader><tab>]"] = { "<cmd>tabnext<cr>", desc = "Next Tab" }
maps.n["<leader><tab>d"] = { "<cmd>tabclose<cr>", desc = "Close Tab" }
maps.n["<leader><tab>["] = { "<cmd>tabprevious<cr>", desc = "Previous Tab" }

-- editing -----------------------------------------------------------------
maps.n["<A-j>"] =
  { "<cmd>execute 'move .+' . v:count1<cr>==", desc = "Move Down" }
maps.n["<A-k>"] =
  { "<cmd>execute 'move .-' . (v:count1 + 1)<cr>==", desc = "Move Up" }
maps.i["<A-j>"] = { "<esc><cmd>m .+1<cr>==gi", desc = "Move Down" }
maps.i["<A-k>"] = { "<esc><cmd>m .-2<cr>==gi", desc = "Move Up" }
maps.v["<A-j>"] = {
  ":<C-u>execute \"'<,'>move '>+\" . v:count1<cr>gv=gv",
  desc = "Move Down",
}
maps.v["<A-k>"] = {
  ":<C-u>execute \"'<,'>move '<-\" . (v:count1 + 1)<cr>gv=gv",
  desc = "Move Up",
}

-- undo break-points
maps.i[","] = { ",<c-g>u" }
maps.i["."] = { ".<c-g>u" }
maps.i[";"] = { ";<c-g>u" }

maps.x["<"] = { "<gv" }
maps.x[">"] = { ">gv" }
maps.n["gco"] = {
  "o<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>",
  desc = "Add Comment Below",
}
maps.n["gcO"] = {
  "O<esc>Vcx<esc><cmd>normal gcc<cr>fxa<bs>",
  desc = "Add Comment Above",
}

-- NOTE: built-in gc/gcc is line-only; gb wraps a selection, gbc the line.
maps.x["gb"] = {
  ":<C-u>lua require('config.blockcomment').toggle()<cr>",
  desc = "Toggle block comment (selection)",
}
maps.n["gbc"] = {
  "<cmd>lua require('config.blockcomment').toggle(true)<cr>",
  desc = "Toggle block comment (line)",
}

-- NOTE: c/C/x/X go to the black hole and visual p/P are swapped, so
-- changing or pasting over text keeps the yank register (from NormalNvim
-- lua/base/4-mappings.lua). x no longer feeds the unnamed register.
map({ "n", "x" }, "c", { '"_c', desc = "Change (no yank)", silent = false })
map(
  { "n", "x" },
  "C",
  { '"_C', desc = "Change to EOL (no yank)", silent = false }
)
map(
  { "n", "x" },
  "x",
  { '"_x', desc = "Delete char (no yank)", silent = false }
)
map(
  { "n", "x" },
  "X",
  { '"_X', desc = "Delete back (no yank)", silent = false }
)
maps.x["p"] = { "P", desc = "Paste (keep register)", silent = false }
maps.x["P"] = { "p", desc = "Paste (yank replaced)", silent = false }

map({ "n", "x" }, "j", { "j", desc = "Down", silent = false })
map({ "n", "x" }, "k", { "k", desc = "Up", silent = false })
map({ "n", "x" }, "<Down>", { "j", desc = "Down", silent = false })
map({ "n", "x" }, "<Up>", { "k", desc = "Up", silent = false })

-- buffers -----------------------------------------------------------------
maps.n["<leader>bb"] = { "<cmd>e #<cr>", desc = "Switch to Other Buffer" }
maps.n["<leader>`"] = { "<cmd>e #<cr>", desc = "Switch to Other Buffer" }
maps.n["<leader>bd"] =
  { function() Snacks.bufdelete() end, desc = "Delete Buffer" }
maps.n["<leader>bo"] =
  { function() Snacks.bufdelete.other() end, desc = "Delete Other Buffers" }
maps.n["<leader>bi"] = {
  function() Snacks.bufdelete.invisible() end,
  desc = "Delete Invisible Buffers",
}
maps.n["<leader>bD"] = { "<cmd>:bd<cr>", desc = "Delete Buffer and Window" }

-- search ------------------------------------------------------------------
map({ "i", "s" }, "<esc>", {
  function()
    vim.cmd("noh")
    vim.snippet.stop()
    return "<esc>"
  end,
  expr = true,
  desc = "Escape and Clear hlsearch",
})
maps.n["<leader>ur"] = {
  "<Cmd>nohlsearch<Bar>diffupdate<Bar>normal! <C-L><CR>",
  desc = "Redraw / Clear hlsearch / Diff Update",
}

-- n/N always search forward/backward, and open folds
maps.n["n"] =
  { "'Nn'[v:searchforward].'zv'", expr = true, desc = "Next Search Result" }
map(
  { "x", "o" },
  "n",
  { "'Nn'[v:searchforward]", expr = true, desc = "Next Search Result" }
)
maps.n["N"] =
  { "'nN'[v:searchforward].'zv'", expr = true, desc = "Prev Search Result" }
map(
  { "x", "o" },
  "N",
  { "'nN'[v:searchforward]", expr = true, desc = "Prev Search Result" }
)

-- files and quit ----------------------------------------------------------
map({ "i", "x", "n", "s" }, "<C-s>", { "<cmd>w<cr><esc>", desc = "Save File" })
maps.n["<leader>K"] = { "<cmd>norm! K<cr>", desc = "Keywordprg" }
maps.n["<leader>l"] = { "<cmd>Lazy<cr>", desc = "Lazy" }
maps.n["<leader>fn"] = { "<cmd>enew<cr>", desc = "New File" }
maps.n["<leader>qq"] = { "<cmd>qa<cr>", desc = "Quit All" }
-- NOTE: <leader>W, not <leader>w: the lower case key is the window group.
maps.n["<leader>W"] = {
  function() require("config.doas").write() end,
  desc = "Write as root",
  silent = false,
}

-- lists and diagnostics ---------------------------------------------------
maps.n["<leader>xl"] = {
  function()
    local open = vim.fn.getloclist(0, { winid = 0 }).winid ~= 0
    try(open and vim.cmd.lclose or vim.cmd.lopen)()
  end,
  desc = "Location List",
}
maps.n["<leader>xq"] = {
  function()
    local open = vim.fn.getqflist({ winid = 0 }).winid ~= 0
    try(open and vim.cmd.cclose or vim.cmd.copen)()
  end,
  desc = "Quickfix List",
}
maps.n["[q"] = { try(vim.cmd.cprev), desc = "Previous Quickfix" }
maps.n["]q"] = { try(vim.cmd.cnext), desc = "Next Quickfix" }

--- Jump to the next/previous diagnostic, optionally of one severity.
--- @param next boolean
--- @param severity? string "ERROR" or "WARN"
--- @return fun()
local function diagnostic_goto(next, severity)
  return function()
    vim.diagnostic.jump({
      count = (next and 1 or -1) * vim.v.count1,
      severity = severity and vim.diagnostic.severity[severity] or nil,
      float = true,
    })
  end
end
maps.n["<leader>cd"] = { vim.diagnostic.open_float, desc = "Line Diagnostics" }
maps.n["]d"] = { diagnostic_goto(true), desc = "Next Diagnostic" }
maps.n["[d"] = { diagnostic_goto(false), desc = "Prev Diagnostic" }
maps.n["]e"] = { diagnostic_goto(true, "ERROR"), desc = "Next Error" }
maps.n["[e"] = { diagnostic_goto(false, "ERROR"), desc = "Prev Error" }
maps.n["]w"] = { diagnostic_goto(true, "WARN"), desc = "Next Warning" }
maps.n["[w"] = { diagnostic_goto(false, "WARN"), desc = "Prev Warning" }

-- todo comments (config/todo.lua)
maps.n["]t"] = {
  function() require("config.todo").jump(true) end,
  desc = "Next Todo Comment",
}
maps.n["[t"] = {
  function() require("config.todo").jump(false) end,
  desc = "Previous Todo Comment",
}
maps.n["<leader>ft"] = {
  function() require("config.todo").grep(false) end,
  desc = "Find todos (fzf)",
}
maps.n["<leader>st"] =
  { function() require("config.todo").grep(false) end, desc = "Todo" }
maps.n["<leader>sT"] =
  { function() require("config.todo").grep(true) end, desc = "Todo/Fix/Fixme" }

-- marks (config/marks.lua)
maps.n["<leader>m?"] = {
  function() require("config.marks").pick() end,
  desc = "Marks in open buffers",
}
maps.n["<leader>m/"] = {
  function() require("config.marks").pick({ project = true }) end,
  desc = "Marks in project",
}

-- ui toggles [ui] ---------------------------------------------------------
maps.n["<leader>uf"] = { ui.toggle_autoformat, desc = "Autoformat [g]" }
maps.n["<leader>uF"] = { ui.toggle_buffer_autoformat, desc = "Autoformat [b]" }
maps.n["<leader>us"] = { ui.toggle_spell, desc = "Spelling [w]" }
maps.n["<leader>uw"] = { ui.toggle_wrap, desc = "Wrap [w]" }
maps.n["<leader>uL"] =
  { ui.toggle_relativenumber, desc = "Relative Number [w]" }
maps.n["<leader>ud"] = { ui.toggle_diagnostics, desc = "Diagnostics [g]" }
maps.n["<leader>ul"] = { ui.toggle_line_numbers, desc = "Line Numbers [w]" }
maps.n["<leader>uc"] = { ui.toggle_conceal, desc = "Conceal Level [w]" }
maps.n["<leader>uA"] = { ui.toggle_tabline, desc = "Tabline [g]" }
maps.n["<leader>uT"] =
  { ui.toggle_buffer_syntax, desc = "Treesitter Highlight [b]" }
maps.n["<leader>ub"] = { ui.toggle_background, desc = "Dark Background [g]" }
maps.n["<leader>uD"] = { ui.toggle_dim, desc = "Dimming [g]" }
maps.n["<leader>ua"] = { ui.toggle_animations, desc = "Animations [g]" }
maps.n["<leader>ug"] = { ui.toggle_indent_guides, desc = "Indent Guides [g]" }
maps.n["<leader>uS"] = { ui.toggle_smooth_scroll, desc = "Smooth Scroll [g]" }
maps.n["<leader>uh"] = { ui.toggle_inlay_hints, desc = "Inlay Hints [b]" }
maps.n["<leader>uk"] =
  { ui.toggle_semantic_tokens, desc = "LSP Semantic Tokens [b]" }
maps.n["<leader>uG"] = { ui.toggle_git_signs, desc = "Git Signs [g]" }
maps.n["<leader>wm"] = { ui.toggle_zoom, desc = "Zoom Mode [w]" }
maps.n["<leader>uZ"] = { ui.toggle_zoom, desc = "Zoom Mode [w]" }
maps.n["<leader>uz"] = { ui.toggle_zen, desc = "Zen Mode [w]" }
maps.n["<leader>dpp"] = { ui.toggle_profiler, desc = "Profiler [g]" }
maps.n["<leader>dph"] =
  { ui.toggle_profiler_highlights, desc = "Profiler Highlights [g]" }
maps.n["<leader>ui"] = { vim.show_pos, desc = "Inspect Pos" }
maps.n["<leader>uI"] = {
  function()
    vim.treesitter.inspect_tree()
    vim.api.nvim_input("I")
  end,
  desc = "Inspect Tree",
}

-- terminal ----------------------------------------------------------------
maps.n["<leader>fT"] =
  { function() Snacks.terminal() end, desc = "Terminal (cwd)" }
map({ "n", "t" }, "<c-/>", {
  function() Snacks.terminal.focus(nil, { cwd = util.root() }) end,
  desc = "Terminal (Root Dir)",
})
map({ "n", "t" }, "<c-_>", {
  function() Snacks.terminal.focus(nil, { cwd = util.root() }) end,
  desc = "which_key_ignore",
})

--- Window navigation from a terminal; inside fzf-lua's terminal (filetype
--- fzf) the key goes to fzf, where ctrl-j/k move its list.
--- @param key string
--- @return fun(): string
local function term_nav(key)
  return function()
    if vim.bo.filetype == "fzf" then return "<C-" .. key .. ">" end
    return "<C-\\><C-n><C-w>" .. key
  end
end
maps.t["<C-h>"] =
  { term_nav("h"), expr = true, desc = "Focus left window", silent = false }
maps.t["<C-j>"] =
  { term_nav("j"), expr = true, desc = "Focus lower window", silent = false }
maps.t["<C-k>"] =
  { term_nav("k"), expr = true, desc = "Focus upper window", silent = false }
maps.t["<C-l>"] =
  { term_nav("l"), expr = true, desc = "Focus right window", silent = false }

-- notes and tasks ---------------------------------------------------------
-- NOTE: uppercase because markdown-plus maps <leader>tw buffer-locally in
-- notes, and a buffer-local complete match beats a longer global one.
maps.n["<leader>T"] = {
  function() require("config.taskwarrior").add_task() end,
  desc = "Add Taskwarrior task",
  silent = false,
}
maps.n["<leader>tmp"] = {
  function()
    local path = "/tmp/nvim-note-" .. os.date("%Y%m%d-%H%M%S") .. ".md"
    vim.cmd("vsplit " .. vim.fn.fnameescape(path))
    vim.bo.filetype = "markdown"
  end,
  desc = "Temporary markdown note (vertical split)",
  silent = false,
}

-- special cases -----------------------------------------------------------
-- NOTE: <Esc> also clears multicursors: vim-tmux-navigator owns 0.13's
-- CTRL-L.
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")
maps.n["<esc>"] = {
  function()
    if #vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = 1 }) > 0 then
      vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
    end
    vim.cmd("noh")
    vim.snippet.stop()
  end,
  desc = "Escape, clear hlsearch and multicursors",
  silent = false,
}

--- Open a target with vim.ui.open without waiting on it.
--- @param target string
local function ui_open(target)
  local _, err = vim.ui.open(target)
  if err then vim.notify(err, vim.log.levels.ERROR) end
end
-- NOTE: built-in gx waits 1s on xdg-open, which on sway runs firefox in
-- the foreground and times out; vim.ui.open already detaches.
maps.n["gx"] = {
  function()
    for _, url in ipairs(require("vim.ui")._get_urls()) do
      ui_open(url)
    end
  end,
  desc = "Open URI under cursor",
  silent = false,
}
maps.x["gx"] = {
  function()
    local lines = vim.fn.getregion(
      vim.fn.getpos("."),
      vim.fn.getpos("v"),
      { type = vim.fn.mode() }
    )
    ui_open(table.concat(vim.iter(lines):map(vim.trim):totable()))
  end,
  desc = "Open selection as URI",
  silent = false,
}

-- -------------------------------------------------------------------------
--
-- ## PLUGIN BINDINGS ######################################################
--
-- -------------------------------------------------------------------------

-- lsp, mason, format ------------------------------------------------------
maps.n["<leader>cm"] = { "<cmd>Mason<cr>", desc = "Mason" }
map({ "n", "x" }, "<leader>cf", {
  function() require("conform").format({ lsp_format = "fallback" }) end,
  desc = "Format",
})
map({ "n", "x" }, "<leader>cF", {
  function()
    require("conform").format({
      formatters = { "injected" },
      timeout_ms = 3000,
    })
  end,
  desc = "Format Injected Langs",
})

-- symbols (outline) -------------------------------------------------------
if is_available("outline.nvim") then
  maps.n["<leader>o"] = { "<cmd>Outline<cr>", desc = "Toggle outline" }
end

-- debug (dap) -------------------------------------------------------------
if is_available("nvim-dap") then
  --- Wrap a launch config so it prompts for its arguments first.
  --- @param config table dap launch config
  --- @return table
  local function get_args(config)
    local args = type(config.args) == "function" and (config.args() or {})
      or config.args
      or {}
    local args_str = type(args) == "table" and table.concat(args, " ") or args
    config = vim.deepcopy(config)
    config.args = function()
      local new_args = vim.fn.expand(vim.fn.input("Run with args: ", args_str))
      if config.type and config.type == "java" then return new_args end
      return require("dap.utils").splitstr(new_args)
    end
    return config
  end

  --- Call a function of the dap module.
  --- @param fn string
  --- @param ... any
  --- @return fun()
  local function dap(fn, ...)
    local args = { ... }
    return function() require("dap")[fn](unpack(args)) end
  end

  maps.n["<leader>dB"] = {
    function()
      require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
    end,
    desc = "Breakpoint Condition",
  }
  maps.n["<leader>db"] =
    { dap("toggle_breakpoint"), desc = "Toggle Breakpoint" }
  maps.n["<leader>dc"] = { dap("continue"), desc = "Run/Continue" }
  maps.n["<leader>da"] = {
    function() require("dap").continue({ before = get_args }) end,
    desc = "Run with Args",
  }
  maps.n["<leader>dC"] = { dap("run_to_cursor"), desc = "Run to Cursor" }
  maps.n["<leader>dg"] = { dap("goto_"), desc = "Go to Line (No Execute)" }
  maps.n["<leader>di"] = { dap("step_into"), desc = "Step Into" }
  maps.n["<leader>dj"] = { dap("down"), desc = "Down" }
  maps.n["<leader>dk"] = { dap("up"), desc = "Up" }
  maps.n["<leader>dl"] = { dap("run_last"), desc = "Run Last" }
  maps.n["<leader>do"] = { dap("step_out"), desc = "Step Out" }
  maps.n["<leader>dO"] = { dap("step_over"), desc = "Step Over" }
  maps.n["<leader>dP"] = { dap("pause"), desc = "Pause" }
  maps.n["<leader>dr"] = {
    function() require("dap").repl.toggle() end,
    desc = "Toggle REPL",
  }
  maps.n["<leader>ds"] = { dap("session"), desc = "Session" }
  maps.n["<leader>dt"] = { dap("terminate"), desc = "Terminate" }
  maps.n["<leader>dw"] = {
    function() require("dap.ui.widgets").hover() end,
    desc = "Widgets",
  }
  maps.n["<leader>du"] =
    { function() require("dapui").toggle({}) end, desc = "Dap UI" }
  map(
    { "n", "x" },
    "<leader>de",
    { function() require("dapui").eval() end, desc = "Eval" }
  )
end

-- build (compiler) --------------------------------------------------------
if is_available("compiler.nvim") then
  maps.n["<leader>r"] = { desc = "run/compile" }
  maps.n["<leader>rr"] = { "<cmd>CompilerOpen<cr>", desc = "Compiler: open" }
  maps.n["<leader>rR"] =
    { "<cmd>CompilerRedo<cr>", desc = "Compiler: redo last" }
  maps.n["<leader>rt"] = {
    "<cmd>CompilerToggleResults<cr>",
    desc = "Compiler: toggle results",
  }
  maps.n["<leader>rs"] = { "<cmd>CompilerStop<cr>", desc = "Compiler: stop" }
end

-- markdown, notes (mdlinks, templates, zk) --------------------------------
maps.n["<leader>fl"] = {
  function() require("config.mdlinks").find_links() end,
  desc = "Find links in buffer",
}
maps.n["<leader>it"] = {
  function() require("config.templates").insert_template() end,
  desc = "Insert template",
}
maps.n["<leader>ic"] = {
  function() require("config.templates").insert_callout() end,
  desc = "Insert callout",
}
if is_available("zk-nvim") then
  maps.n["<leader>zn"] = {
    "<cmd>ZkNewPrompt<cr>",
    desc = "Zk new note (prompt/date)",
    silent = false,
  }
end

-- git (snacks) ------------------------------------------------------------
if vim.fn.executable("lazygit") == 1 then
  maps.n["<leader>gg"] = {
    function() Snacks.lazygit({ cwd = util.git_root() }) end,
    desc = "Lazygit (Root Dir)",
  }
  maps.n["<leader>gG"] =
    { function() Snacks.lazygit() end, desc = "Lazygit (cwd)" }
end
maps.n["<leader>gL"] =
  { function() Snacks.picker.git_log() end, desc = "Git Log (cwd)" }
maps.n["<leader>gb"] =
  { function() Snacks.picker.git_log_line() end, desc = "Git Blame Line" }
maps.n["<leader>gf"] = {
  function() Snacks.picker.git_log_file() end,
  desc = "Git Current File History",
}
maps.n["<leader>gl"] = {
  function() Snacks.picker.git_log({ cwd = util.git_root() }) end,
  desc = "Git Log",
}
map(
  { "n", "x" },
  "<leader>gB",
  { function() Snacks.gitbrowse() end, desc = "Git Browse (open)" }
)
map({ "n", "x" }, "<leader>gY", {
  function()
    Snacks.gitbrowse({
      open = function(url) vim.fn.setreg("+", url) end,
      notify = false,
    })
  end,
  desc = "Git Browse (copy)",
})
maps.n["<leader>gd"] =
  { function() Snacks.picker.git_diff() end, desc = "Git Diff (hunks)" }
maps.n["<leader>gD"] = {
  function() Snacks.picker.git_diff({ base = "origin", group = true }) end,
  desc = "Git Diff (origin)",
}
maps.n["<leader>gs"] =
  { function() Snacks.picker.git_status() end, desc = "Git Status" }
maps.n["<leader>gS"] =
  { function() Snacks.picker.git_stash() end, desc = "Git Stash" }
maps.n["<leader>gi"] =
  { function() Snacks.picker.gh_issue() end, desc = "GitHub Issues (open)" }
maps.n["<leader>gI"] = {
  function() Snacks.picker.gh_issue({ state = "all" }) end,
  desc = "GitHub Issues (all)",
}
maps.n["<leader>gp"] = {
  function() Snacks.picker.gh_pr() end,
  desc = "GitHub Pull Requests (open)",
}
maps.n["<leader>gP"] = {
  function() Snacks.picker.gh_pr({ state = "all" }) end,
  desc = "GitHub Pull Requests (all)",
}

-- search (fzf-lua, grug-far, snacks picker) -------------------------------
--- Snacks picker scoped to the project root, or to the cwd.
--- @param source string picker source
--- @param cwd? boolean use the cwd instead of the root
--- @return fun()
local function pick(source, cwd)
  return function()
    Snacks.picker[source]({ cwd = not cwd and util.root() or nil })
  end
end

--- Call an fzf-lua picker.
--- @param name string
--- @return fun()
local function fzf(name)
  return function() require("fzf-lua")[name]() end
end

maps.n["<leader>ff"] = { fzf("files"), desc = "Find files (fzf)" }
maps.n["<leader>fg"] = { fzf("live_grep"), desc = "Live grep (fzf)" }
maps.n["<leader>fb"] = { fzf("buffers"), desc = "Buffers (fzf)" }
maps.n["<leader>fh"] = { fzf("help_tags"), desc = "Help tags (fzf)" }
maps.n["<leader>fr"] = { fzf("oldfiles"), desc = "Recent files (fzf)" }
maps.n["<leader>fw"] =
  { fzf("grep_cword"), desc = "Grep word under cursor (fzf)" }
maps.n["<leader>fs"] = { fzf("live_grep"), desc = "Search in project (fzf)" }
maps.n["<leader>/"] = { fzf("live_grep"), desc = "Search in project (fzf)" }

map({ "n", "x" }, "<leader>sr", {
  function()
    local ext = vim.bo.buftype == "" and vim.fn.expand("%:e")
    require("grug-far").open({
      transient = true,
      prefills = {
        filesFilter = ext and ext ~= "" and "*." .. ext or nil,
      },
    })
  end,
  desc = "Search and Replace",
})

maps.n["<leader>,"] =
  { function() Snacks.picker.buffers() end, desc = "Buffers" }
maps.n["<leader>:"] = {
  function() Snacks.picker.command_history() end,
  desc = "Command History",
}
maps.n["<leader><space>"] = { pick("files"), desc = "Find Files (Root Dir)" }
maps.n["<leader>fB"] = {
  function() Snacks.picker.buffers({ hidden = true, nofile = true }) end,
  desc = "Buffers (all)",
}
maps.n["<leader>fc"] = {
  function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end,
  desc = "Find Config File",
}
maps.n["<leader>fF"] = { pick("files", true), desc = "Find Files (cwd)" }
maps.n["<leader>fR"] = {
  function() Snacks.picker.recent({ filter = { cwd = true } }) end,
  desc = "Recent (cwd)",
}
maps.n["<leader>fp"] =
  { function() Snacks.picker.projects() end, desc = "Projects" }
maps.n["<leader>sb"] =
  { function() Snacks.picker.lines() end, desc = "Buffer Lines" }
maps.n["<leader>sB"] =
  { function() Snacks.picker.grep_buffers() end, desc = "Grep Open Buffers" }
maps.n["<leader>sg"] = { pick("grep"), desc = "Grep (Root Dir)" }
maps.n["<leader>sG"] = { pick("grep", true), desc = "Grep (cwd)" }
maps.n["<leader>sp"] =
  { function() Snacks.picker.lazy() end, desc = "Search for Plugin Spec" }
map(
  { "n", "x" },
  "<leader>sw",
  { pick("grep_word"), desc = "Visual selection or word (Root Dir)" }
)
map(
  { "n", "x" },
  "<leader>sW",
  { pick("grep_word", true), desc = "Visual selection or word (cwd)" }
)
maps.n['<leader>s"'] =
  { function() Snacks.picker.registers() end, desc = "Registers" }
maps.n["<leader>s/"] =
  { function() Snacks.picker.search_history() end, desc = "Search History" }
maps.n["<leader>sa"] =
  { function() Snacks.picker.autocmds() end, desc = "Autocmds" }
maps.n["<leader>sc"] = {
  function() Snacks.picker.command_history() end,
  desc = "Command History",
}
maps.n["<leader>sC"] =
  { function() Snacks.picker.commands() end, desc = "Commands" }
maps.n["<leader>sd"] =
  { function() Snacks.picker.diagnostics() end, desc = "Diagnostics" }
maps.n["<leader>sD"] = {
  function() Snacks.picker.diagnostics_buffer() end,
  desc = "Buffer Diagnostics",
}
maps.n["<leader>sh"] =
  { function() Snacks.picker.help() end, desc = "Help Pages" }
maps.n["<leader>sH"] =
  { function() Snacks.picker.highlights() end, desc = "Highlights" }
maps.n["<leader>si"] = { function() Snacks.picker.icons() end, desc = "Icons" }
maps.n["<leader>sj"] = { function() Snacks.picker.jumps() end, desc = "Jumps" }
maps.n["<leader>sk"] =
  { function() Snacks.picker.keymaps() end, desc = "Keymaps" }
maps.n["<leader>sl"] =
  { function() Snacks.picker.loclist() end, desc = "Location List" }
maps.n["<leader>sM"] =
  { function() Snacks.picker.man() end, desc = "Man Pages" }
maps.n["<leader>sm"] = { function() Snacks.picker.marks() end, desc = "Marks" }
maps.n["<leader>sR"] =
  { function() Snacks.picker.resume() end, desc = "Resume" }
maps.n["<leader>sq"] =
  { function() Snacks.picker.qflist() end, desc = "Quickfix List" }
maps.n["<leader>su"] =
  { function() Snacks.picker.undo() end, desc = "Undotree" }
maps.n["<leader>uC"] =
  { function() Snacks.picker.colorschemes() end, desc = "Colorschemes" }

-- motion (flash, tmux) ----------------------------------------------------
if is_available("flash.nvim") then
  map(
    { "n", "x", "o" },
    "s",
    { function() require("flash").jump() end, desc = "Flash" }
  )
  map(
    { "n", "x", "o" },
    "S",
    { function() require("flash").treesitter() end, desc = "Flash Treesitter" }
  )
  maps.o["r"] =
    { function() require("flash").remote() end, desc = "Remote Flash" }
  map({ "o", "x" }, "R", {
    function() require("flash").treesitter_search() end,
    desc = "Treesitter Search",
  })
  maps.c["<c-s>"] =
    { function() require("flash").toggle() end, desc = "Toggle Flash Search" }
  map({ "n", "o", "x" }, "<c-space>", {
    function()
      require("flash").treesitter({
        actions = { ["<c-space>"] = "next", ["<BS>"] = "prev" },
      })
    end,
    desc = "Treesitter Incremental Selection",
  })
end
if is_available("vim-tmux-navigator") then
  maps.n["<C-\\>"] =
    { "<cmd>TmuxNavigatePrevious<cr>", desc = "Go to the previous pane" }
  maps.n["<C-h>"] =
    { "<cmd>TmuxNavigateLeft<cr>", desc = "Got to the left pane" }
  maps.n["<C-j>"] =
    { "<cmd>TmuxNavigateDown<cr>", desc = "Got to the down pane" }
  maps.n["<C-k>"] = { "<cmd>TmuxNavigateUp<cr>", desc = "Got to the up pane" }
  maps.n["<C-l>"] =
    { "<cmd>TmuxNavigateRight<cr>", desc = "Got to the right pane" }
end

-- files (yazi, snacks explorer) -------------------------------------------
if is_available("yazi.nvim") then
  maps.n["<leader>fz"] = { "<cmd>Yazi<cr>", desc = "Yazi" }
end
maps.n["<leader>fe"] = {
  function() Snacks.explorer({ cwd = util.root() }) end,
  desc = "Explorer Snacks (root dir)",
}
maps.n["<leader>fE"] =
  { function() Snacks.explorer() end, desc = "Explorer Snacks (cwd)" }
maps.n["<leader>e"] =
  { "<leader>fe", desc = "Explorer Snacks (root dir)", remap = true }
maps.n["<leader>E"] =
  { "<leader>fE", desc = "Explorer Snacks (cwd)", remap = true }

-- session (persistence) ---------------------------------------------------
if is_available("persistence.nvim") then
  maps.n["<leader>qs"] = {
    function() require("persistence").load() end,
    desc = "Restore Session",
  }
  maps.n["<leader>qS"] = {
    function() require("persistence").select() end,
    desc = "Select Session",
  }
  maps.n["<leader>ql"] = {
    function() require("persistence").load({ last = true }) end,
    desc = "Restore Last Session",
  }
  maps.n["<leader>qd"] = {
    function() require("persistence").stop() end,
    desc = "Don't Save Current Session",
  }
end

-- keys (which-key) --------------------------------------------------------
if is_available("which-key.nvim") then
  maps.n["<leader>?"] = {
    function() require("which-key").show({ global = false }) end,
    desc = "Buffer Keymaps (which-key)",
  }
  maps.n["<c-w><space>"] = {
    function() require("which-key").show({ keys = "<c-w>", loop = true }) end,
    desc = "Window Hydra Mode (which-key)",
  }
end

-- bars (bufferline) -------------------------------------------------------
if is_available("bufferline.nvim") then
  maps.n["<leader>bp"] =
    { "<Cmd>BufferLineTogglePin<CR>", desc = "Toggle Pin" }
  maps.n["<leader>bP"] = {
    "<Cmd>BufferLineGroupClose ungrouped<CR>",
    desc = "Delete Non-Pinned Buffers",
  }
  maps.n["<leader>br"] = {
    "<Cmd>BufferLineCloseRight<CR>",
    desc = "Delete Buffers to the Right",
  }
  maps.n["<leader>bl"] =
    { "<Cmd>BufferLineCloseLeft<CR>", desc = "Delete Buffers to the Left" }
  maps.n["<S-h>"] = { "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" }
  maps.n["<S-l>"] = { "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" }
  maps.n["[b"] = { "<cmd>BufferLineCyclePrev<cr>", desc = "Prev Buffer" }
  maps.n["]b"] = { "<cmd>BufferLineCycleNext<cr>", desc = "Next Buffer" }
  maps.n["[B"] = { "<cmd>BufferLineMovePrev<cr>", desc = "Move buffer prev" }
  maps.n["]B"] = { "<cmd>BufferLineMoveNext<cr>", desc = "Move buffer next" }
  maps.n["<leader>bj"] = { "<cmd>BufferLinePick<cr>", desc = "Pick Buffer" }
end

-- messages (noice) --------------------------------------------------------
if is_available("noice.nvim") then
  maps.n["<leader>sn"] = { desc = "noice" }
  maps.c["<S-Enter>"] = {
    function() require("noice").redirect(vim.fn.getcmdline()) end,
    desc = "Redirect Cmdline",
  }
  maps.n["<leader>snl"] = {
    function() require("noice").cmd("last") end,
    desc = "Noice Last Message",
  }
  maps.n["<leader>snh"] =
    { function() require("noice").cmd("history") end, desc = "Noice History" }
  maps.n["<leader>sna"] =
    { function() require("noice").cmd("all") end, desc = "Noice All" }
  maps.n["<leader>snd"] =
    { function() require("noice").cmd("dismiss") end, desc = "Dismiss All" }
  maps.n["<leader>snt"] = {
    function() require("noice").cmd("pick") end,
    desc = "Noice Picker (Telescope/FzfLua)",
  }
  map({ "i", "n", "s" }, "<c-f>", {
    function()
      if not require("noice.lsp").scroll(4) then return "<c-f>" end
    end,
    expr = true,
    desc = "Scroll Forward",
  })
  map({ "i", "n", "s" }, "<c-b>", {
    function()
      if not require("noice.lsp").scroll(-4) then return "<c-b>" end
    end,
    expr = true,
    desc = "Scroll Backward",
  })
end

-- ai (codecompanion, minuet) ----------------------------------------------
if is_available("codecompanion.nvim") then
  maps.n["<leader>ac"] = { desc = "codecompanion" }
  map(
    { "n", "x" },
    "<leader>acc",
    { "<cmd>CodeCompanionChat Toggle<cr>", desc = "Toggle chat" }
  )
  map(
    { "n", "x" },
    "<leader>aca",
    { "<cmd>CodeCompanionActions<cr>", desc = "Actions" }
  )
  map(
    { "n", "x" },
    "<leader>aci",
    { ":CodeCompanion ", desc = "Inline assistant" }
  )
  maps.x["<leader>acp"] =
    { "<cmd>CodeCompanionChat Add<cr>", desc = "Add selection to chat" }
end
if is_available("minuet-ai.nvim") then
  maps.n["<leader>am"] = { desc = "minuet (fim)" }
  maps.n["<leader>amt"] =
    { "<cmd>Minuet virtualtext toggle<cr>", desc = "Toggle ghost text" }
  maps.n["<leader>amb"] = {
    "<cmd>Minuet blink toggle<cr>",
    desc = "Toggle blink auto-complete",
  }
  maps.n["<leader>amm"] =
    { "<cmd>Minuet change_model<cr>", desc = "Change model" }
  maps.n["<leader>ams"] = {
    function() require("config.localllm").status() end,
    desc = "Local LLM status",
  }
end

-- docs (devdocs) ----------------------------------------------------------
if is_available("devdocs.nvim") then
  maps.n["<leader>D"] = { desc = "devdocs" }
  maps.n["<leader>Do"] = { "<cmd>DevDocs get<cr>", desc = "Open devdocs" }
  maps.n["<leader>Di"] =
    { "<cmd>DevDocs install<cr>", desc = "Install devdocs" }
  maps.n["<leader>Df"] =
    { "<cmd>DevDocs fetch<cr>", desc = "Fetch devdocs index" }
  maps.n["<leader>Dd"] = { "<cmd>DevDocs delete<cr>", desc = "Delete devdocs" }
end

-- snacks (scratch, notifier, profiler) ------------------------------------
maps.n["<leader>."] =
  { function() Snacks.scratch() end, desc = "Toggle Scratch Buffer" }
maps.n["<leader>S"] =
  { function() Snacks.scratch.select() end, desc = "Select Scratch Buffer" }
maps.n["<leader>dps"] = {
  function() Snacks.profiler.scratch() end,
  desc = "Profiler Scratch Buffer",
}
maps.n["<leader>n"] = {
  function() Snacks.picker.notifications() end,
  desc = "Notification History",
}
maps.n["<leader>un"] = {
  function() Snacks.notifier.hide() end,
  desc = "Dismiss All Notifications",
}

-- media (ytfzf) -----------------------------------------------------------
maps.n["<leader>yt"] = {
  function() require("config.ytfzf").search() end,
  desc = "YouTube search (yt-dlp + fzf)",
}

-- practice (codewars) -----------------------------------------------------
if is_available("codewars.nvim") then
  maps.n["<leader>C"] = { desc = "codewars" }
  maps.n["<leader>Cf"] = { "<cmd>CW focus<cr>", desc = "Today's focus" }
  maps.n["<leader>Cl"] = { "<cmd>CW list<cr>", desc = "List kata" }
  maps.n["<leader>Ct"] = { "<cmd>CW test<cr>", desc = "Test" }
  maps.n["<leader>Ca"] = { "<cmd>CW attempt<cr>", desc = "Attempt" }
  maps.n["<leader>Cs"] = { "<cmd>CW submit<cr>", desc = "Submit" }
  maps.n["<leader>Cd"] = { "<cmd>CW doctor<cr>", desc = "Doctor" }
end

util.set_mappings(maps)

-- -------------------------------------------------------------------------
--
-- ## BUFFER BINDINGS ######################################################
--
-- -------------------------------------------------------------------------

--- Code action kinds the clients of a buffer advertise.
--- @param bufnr integer
--- @return string[]
local function code_action_kinds(bufnr)
  local ret = {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    vim.list_extend(
      ret,
      vim.tbl_get(
        client,
        "server_capabilities",
        "codeActionProvider",
        "codeActionKinds"
      ) or {}
    )
    local regs = client.dynamic_capabilities:get(
      "codeActionProvider",
      { bufnr = bufnr }
    ) or {}
    for _, reg in ipairs(regs) do
      vim.list_extend(
        ret,
        vim.tbl_get(reg, "registerOptions", "codeActionKinds") or {}
      )
    end
  end
  return ret
end

--- Apply one code action kind without a prompt.
--- @param kind string
--- @return fun()
local function code_action(kind)
  return function()
    vim.lsp.buf.code_action({
      apply = true,
      context = { only = { kind }, diagnostics = {} },
    })
  end
end

-- lsp_mappings ------------------------------------------------------------

--- LSP keymaps for a buffer, each gated on what the client supports.
--- @param client vim.lsp.Client
--- @param bufnr integer
--- @return table maps
function M.lsp_mappings(client, bufnr)
  local lsp = util.new_maps()
  --- @param method string LSP method, "textDocument/" implied
  --- @return boolean
  local function has(method)
    return client:supports_method(
      method:find("/") and method or ("textDocument/" .. method),
      bufnr
    )
  end
  local words = has("documentHighlight") and Snacks.words.is_enabled()

  lsp.n["<leader>cl"] =
    { function() Snacks.picker.lsp_config() end, desc = "Lsp Info" }
  lsp.n["<leader>cs"] =
    { vim.lsp.buf.signature_help, desc = "Signature help", silent = false }
  if has("definition") then
    lsp.n["gd"] = {
      function() Snacks.picker.lsp_definitions() end,
      desc = "Goto Definition",
    }
  end
  lsp.n["gr"] = {
    function() Snacks.picker.lsp_references() end,
    nowait = true,
    desc = "References",
  }
  lsp.n["gI"] = {
    function() Snacks.picker.lsp_implementations() end,
    desc = "Goto Implementation",
  }
  lsp.n["gy"] = {
    function() Snacks.picker.lsp_type_definitions() end,
    desc = "Goto T[y]pe Definition",
  }
  lsp.n["gD"] = { vim.lsp.buf.declaration, desc = "Goto Declaration" }
  lsp.n["K"] = { function() return vim.lsp.buf.hover() end, desc = "Hover" }
  if has("signatureHelp") then
    lsp.n["gK"] = {
      function() return vim.lsp.buf.signature_help() end,
      desc = "Signature Help",
    }
    lsp.i["<c-k>"] = {
      function() return vim.lsp.buf.signature_help() end,
      desc = "Signature Help",
    }
  end
  if has("codeAction") then
    lsp.n["<leader>ca"] = { vim.lsp.buf.code_action, desc = "Code Action" }
    lsp.x["<leader>ca"] = lsp.n["<leader>ca"]
    lsp.n["<leader>cA"] = { code_action("source"), desc = "Source Action" }
    local organize = vim.iter(code_action_kinds(bufnr)):any(
      function(a) return a:find("^source%.organizeImports%.?") ~= nil end
    )
    if organize then
      lsp.n["<leader>co"] = {
        code_action("source.organizeImports"),
        desc = "Organize Imports",
      }
    end
  end
  if has("codeLens") then
    lsp.n["<leader>cc"] = { vim.lsp.codelens.run, desc = "Run Codelens" }
    lsp.x["<leader>cc"] = lsp.n["<leader>cc"]
    lsp.n["<leader>cC"] =
      { vim.lsp.codelens.refresh, desc = "Refresh & Display Codelens" }
  end
  if has("workspace/didRenameFiles") or has("workspace/willRenameFiles") then
    lsp.n["<leader>cR"] =
      { function() Snacks.rename.rename_file() end, desc = "Rename File" }
  end
  if has("rename") then
    lsp.n["<leader>cr"] = { vim.lsp.buf.rename, desc = "Rename" }
  end
  if words then
    lsp.n["]]"] = {
      function() Snacks.words.jump(vim.v.count1) end,
      desc = "Next Reference",
    }
    lsp.n["[["] = {
      function() Snacks.words.jump(-vim.v.count1) end,
      desc = "Prev Reference",
    }
    lsp.n["<a-n>"] = {
      function() Snacks.words.jump(vim.v.count1, true) end,
      desc = "Next Reference",
    }
    lsp.n["<a-p>"] = {
      function() Snacks.words.jump(-vim.v.count1, true) end,
      desc = "Prev Reference",
    }
  end
  if has("documentSymbol") then
    lsp.n["<leader>ss"] = {
      function()
        Snacks.picker.lsp_symbols({
          filter = require("config.icons").kind_filter,
        })
      end,
      desc = "LSP Symbols",
    }
  end
  if has("workspace/symbol") then
    lsp.n["<leader>sS"] = {
      function()
        Snacks.picker.lsp_workspace_symbols({
          filter = require("config.icons").kind_filter,
        })
      end,
      desc = "LSP Workspace Symbols",
    }
  end
  if has("callHierarchy/incomingCalls") then
    lsp.n["gai"] = {
      function() Snacks.picker.lsp_incoming_calls() end,
      desc = "C[a]lls Incoming",
    }
  end
  if has("callHierarchy/outgoingCalls") then
    lsp.n["gao"] = {
      function() Snacks.picker.lsp_outgoing_calls() end,
      desc = "C[a]lls Outgoing",
    }
  end
  return lsp
end

--- Apply the LSP keymaps of a client to a buffer.
--- @param client vim.lsp.Client
--- @param bufnr integer
function M.apply_lsp_mappings(client, bufnr)
  util.set_mappings(M.lsp_mappings(client, bufnr), { buffer = bufnr })
end

-- ft_mappings -------------------------------------------------------------

--- Filetype keymap builders, keyed by filetype.
--- @type table<string, fun(bufnr: integer): table>
M.ft_mappings = {}

M.ft_mappings.markdown = function(bufnr)
  local ft = util.new_maps()
  ft.n["<leader>if"] = {
    function() require("config.markdown").insert_file_link(bufnr) end,
    desc = "Insert file link",
    silent = false,
  }
  ft.n["gf"] = {
    function() require("config.markdown").gf_with_anchor() end,
    desc = "gf markdown file#heading",
    silent = false,
  }
  ft.n["gp"] = {
    function() require("config.mdlinks").peek() end,
    desc = "Peek link in float",
  }
  return ft
end
M.ft_mappings.markdown_inline = M.ft_mappings.markdown

M.ft_mappings.python = function()
  local ft = util.new_maps()
  ft.n["<leader>cv"] = {
    function() require("config.python").pick_venv() end,
    desc = "Select VirtualEnv",
  }
  ft.n["<leader>cD"] = {
    function() require("config.python").pydoc() end,
    desc = "Pydoc (venv)",
  }
  if is_available("nvim-dap-python") then
    ft.n["<leader>dPt"] = {
      function() require("dap-python").test_method() end,
      desc = "Debug Method",
    }
    ft.n["<leader>dPc"] = {
      function() require("dap-python").test_class() end,
      desc = "Debug Class",
    }
  end
  return ft
end

M.ft_mappings.lua = function()
  local ft = util.new_maps()
  ft.n["<localleader>r"] =
    { function() Snacks.debug.run() end, desc = "Run Lua" }
  ft.x["<localleader>r"] = ft.n["<localleader>r"]
  return ft
end

M.ft_mappings.rust = function()
  local ft = util.new_maps()
  ft.n["<leader>dr"] = {
    function() vim.cmd.RustLsp("debuggables") end,
    desc = "Rust Debuggables",
    silent = false,
  }
  return ft
end

--- Apply the keymaps of a filetype to a buffer.
--- @param filetype string
--- @param bufnr integer
function M.apply_ft_mappings(filetype, bufnr)
  local build = M.ft_mappings[filetype]
  if build then util.set_mappings(build(bufnr), { buffer = bufnr }) end
end

-- gitsigns_mappings -------------------------------------------------------

--- Gitsigns hunk keymaps for a buffer it attached to.
--- @param bufnr integer
function M.apply_gitsigns_mappings(bufnr)
  local gs = package.loaded.gitsigns
  local git = util.new_maps()
  git.n["]h"] = {
    function()
      if vim.wo.diff then
        vim.cmd.normal({ "]c", bang = true })
      else
        gs.nav_hunk("next")
      end
    end,
    desc = "Next Hunk",
  }
  git.n["[h"] = {
    function()
      if vim.wo.diff then
        vim.cmd.normal({ "[c", bang = true })
      else
        gs.nav_hunk("prev")
      end
    end,
    desc = "Prev Hunk",
  }
  git.n["]H"] = { function() gs.nav_hunk("last") end, desc = "Last Hunk" }
  git.n["[H"] = { function() gs.nav_hunk("first") end, desc = "First Hunk" }
  for _, mode in ipairs({ "n", "x" }) do
    git[mode]["<leader>ghs"] =
      { ":Gitsigns stage_hunk<CR>", desc = "Stage Hunk" }
    git[mode]["<leader>ghr"] =
      { ":Gitsigns reset_hunk<CR>", desc = "Reset Hunk" }
  end
  git.n["<leader>ghS"] = { gs.stage_buffer, desc = "Stage Buffer" }
  git.n["<leader>ghu"] = { gs.undo_stage_hunk, desc = "Undo Stage Hunk" }
  git.n["<leader>ghR"] = { gs.reset_buffer, desc = "Reset Buffer" }
  git.n["<leader>ghp"] =
    { gs.preview_hunk_inline, desc = "Preview Hunk Inline" }
  git.n["<leader>ghb"] =
    { function() gs.blame_line({ full = true }) end, desc = "Blame Line" }
  git.n["<leader>ghB"] = { function() gs.blame() end, desc = "Blame Buffer" }
  git.n["<leader>ghd"] = { gs.diffthis, desc = "Diff This" }
  git.n["<leader>ghD"] =
    { function() gs.diffthis("~") end, desc = "Diff This ~" }
  for _, mode in ipairs({ "o", "x" }) do
    git[mode]["ih"] =
      { ":<C-U>Gitsigns select_hunk<CR>", desc = "GitSigns Select Hunk" }
  end
  util.set_mappings(git, { buffer = bufnr })
end

-- textobject_mappings -----------------------------------------------------

-- ]f/[f function, ]c/[c class, ]a/[a parameter; uppercase jumps to the end.
local moves = {
  goto_next_start = {
    ["]f"] = "@function.outer",
    ["]c"] = "@class.outer",
    ["]a"] = "@parameter.inner",
  },
  goto_next_end = {
    ["]F"] = "@function.outer",
    ["]C"] = "@class.outer",
    ["]A"] = "@parameter.inner",
  },
  goto_previous_start = {
    ["[f"] = "@function.outer",
    ["[c"] = "@class.outer",
    ["[a"] = "@parameter.inner",
  },
  goto_previous_end = {
    ["[F"] = "@function.outer",
    ["[C"] = "@class.outer",
    ["[A"] = "@parameter.inner",
  },
}

--- Treesitter textobject move keymaps for a buffer whose parser has a
--- textobjects query.
--- @param bufnr integer
function M.apply_textobject_mappings(bufnr)
  local ts = util.new_maps()
  for method, keys in pairs(moves) do
    for key, query in pairs(keys) do
      local part = query:gsub("@", ""):gsub("%..*", "")
      local desc = (key:sub(1, 1) == "[" and "Prev " or "Next ")
        .. part:sub(1, 1):upper()
        .. part:sub(2)
        .. (key:sub(2, 2) == key:sub(2, 2):upper() and " End" or " Start")
      local entry = {
        function()
          -- NOTE: keep ]c / [c as diff hunk jumps in diff mode.
          if vim.wo.diff and key:find("[cC]") then
            return vim.cmd("normal! " .. key)
          end
          require("nvim-treesitter-textobjects.move")[method](
            query,
            "textobjects"
          )
        end,
        desc = desc,
      }
      for _, mode in ipairs({ "n", "x", "o" }) do
        ts[mode][key] = entry
      end
    end
  end
  util.set_mappings(ts, { buffer = bufnr })
end

return M
