-- Lazy
-- Plugin manager bootstrap and setup (lazy.nvim until the vim.pack move).

--    Sections:
--      -> bootstrap
--      -> setup

-- bootstrap ---------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "--branch=stable",
    "https://github.com/folke/lazy.nvim.git",
    lazypath,
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- setup -------------------------------------------------------------------
require("lazy").setup({
  spec = {
    { "folke/lazy.nvim", version = "*" },
    { import = "plugins" },
  },
  defaults = {
    lazy = true,
    version = false,
  },
  -- NOTE: without `fallback` a fresh machine errors with "Local plugin does
  -- not exist at ~/github/lain.nvim".
  dev = {
    path = "~/github",
    patterns = { "identityapproved" },
    fallback = true,
  },
  install = { colorscheme = { "lain" } },
  checker = {
    enabled = true,
    notify = false,
  },
  performance = {
    rtp = {
      disabled_plugins = {
        "gzip",
        -- NOTE: 0.13's built-in dir buffer owns directories; netrw would
        -- race it.
        "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        -- NOTE: 0.13 renamed plugin/zipPlugin.vim to plugin/zip.lua.
        "zip",
        "zipPlugin",
      },
    },
  },
})
