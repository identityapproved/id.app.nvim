-- Options
-- Editor options, environment and feature globals. Base options adapted
-- from LazyVim 16.0.3 lua/lazyvim/config/options.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim); own overrides follow.

--    Sections:
--      -> options
--      -> environment
--      -> globals

local opt = vim.opt

-- Options -----------------------------------------------------------------
opt.autowrite = true
-- Off over ssh so the OSC 52 clipboard integration takes over.
opt.clipboard = vim.env.SSH_CONNECTION and "" or "unnamedplus"
opt.completeopt = "menu,menuone,noselect"
opt.confirm = true
opt.cursorline = true
opt.expandtab = true
opt.fillchars = {
  foldopen = "",
  foldclose = "",
  fold = " ",
  foldsep = " ",
  diff = "╱",
  eob = " ",
}
opt.foldlevel = 99
opt.foldmethod = "indent"
opt.foldtext = ""
opt.formatexpr = "v:lua.require'conform'.formatexpr()"
opt.formatoptions = "jcroqlnt"
opt.grepformat = "%f:%l:%c:%m"
opt.grepprg = "rg --vimgrep"
opt.ignorecase = true
opt.jumpoptions = "view"
opt.laststatus = 3
opt.linebreak = true
opt.list = true
opt.mouse = "a"
opt.number = true
opt.pumblend = 10
opt.pumheight = 10
opt.relativenumber = true
opt.ruler = false
opt.scrolloff = 4
opt.sessionoptions = {
  "buffers",
  "curdir",
  "tabpages",
  "winsize",
  "help",
  "globals",
  "skiprtp",
  "folds",
}
opt.shiftround = true
opt.shiftwidth = 2
opt.shortmess:append({ W = true, I = true, c = true, C = true })
opt.showmode = false
opt.sidescrolloff = 8
opt.signcolumn = "yes"
opt.smartcase = true
opt.smartindent = true
opt.smoothscroll = true
opt.spelllang = { "en" }
opt.splitbelow = true
opt.splitkeep = "screen"
opt.splitright = true
opt.statuscolumn = [[%!v:lua.require'snacks.statuscolumn'.get()]]
opt.tabstop = 2
opt.termguicolors = true
opt.timeoutlen = 300
opt.undofile = true
opt.undolevels = 10000
opt.updatetime = 200
opt.virtualedit = "block"
opt.wildmode = "longest:full,full"
opt.winminwidth = 5
opt.wrap = false
opt.conceallevel = 0
opt.inccommand = "split"
-- :Man for K over a word
opt.keywordprg = ":Man"
opt.swapfile = false
opt.backup = false
opt.writebackup = false

-- Environment -------------------------------------------------------------
vim.env.ZK_NOTEBOOK_DIR = vim.env.HOME .. "/zettelnotes"

-- NOTE: Mason's bin on PATH so vim.lsp resolves Mason-only servers
-- (basedpyright, lua_ls, ...); appended so it cannot shadow system binaries.
do
  local mason_bin = vim.fn.expand("$HOME/.local/share/nvim/mason/bin")
  if
    not (":" .. vim.env.PATH .. ":"):find(":" .. mason_bin .. ":", 1, true)
  then
    vim.env.PATH = vim.env.PATH .. ":" .. mason_bin
  end
end

-- no automatic signature popups; <leader>cs shows them on demand
vim.lsp.handlers["textDocument/signatureHelp"] = function() end

-- plugin deprecation notices are noise here
vim.deprecate = function() end

-- Globals -----------------------------------------------------------------
vim.g.maplocalleader = " "
vim.g.markdown_recommended_style = 0

-- format on save; vim.b.autoformat overrides per buffer (<leader>uf / uF)
vim.g.autoformat = true

-- NOTE: thresholds for config.bigfile.is_big_file, which gates our own
-- per-buffer work (markdown save normalizer, colorizer). Far below
-- NormalNvim's 5Mb/50k because this laptop is slow; snacks.bigfile keeps
-- its own larger threshold for the treesitter/LSP cutoff.
vim.g.big_file = { size = 1024 * 512, lines = 10000 }
