local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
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

require("lazy").setup({
  spec = {
    -- add LazyVim and import its plugins
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    -- import LazyVim extras
    { import = "lazyvim.plugins.extras.dap.core" },
    -- The Go extra declares gopls, goimports, gofumpt and delve, and all four
    -- are `pkg:golang/...` in the Mason registry -- Mason builds them with
    -- `go install`. Without a Go toolchain every one fails on startup, so the
    -- import is gated. lazy.nvim evaluates `cond` before importing
    -- (lazy/core/plugin.lua:136), so nothing from it is declared at all.
    { import = "lazyvim.plugins.extras.lang.go", cond = vim.fn.executable("go") == 1 },
    { import = "lazyvim.plugins.extras.lang.python" },
    { import = "lazyvim.plugins.extras.lang.rust" },
    -- import/override with your plugins
    { import = "plugins" },
  },
  defaults = {
    -- By default, only LazyVim plugins will be lazy-loaded. Your custom plugins will load during startup.
    -- If you know what you're doing, you can set this to `true` to have all your custom plugins lazy-loaded by default.
    lazy = false,
    -- It's recommended to leave version=false for now, since a lot the plugin that support versioning,
    -- have outdated releases, which may break your Neovim install.
    version = false, -- always use the latest git commit
    -- version = "*", -- try installing the latest stable version for plugins that support semver
  },
  -- Use the local checkout of my own plugins when it exists, otherwise clone
  -- from GitHub. Without `fallback` a fresh machine errors with
  -- "Local plugin does not exist at ~/github/lain.nvim".
  dev = {
    path = "~/github",
    patterns = { "identityapproved" },
    fallback = true,
  },
  -- lain only, no fallback: a load failure should be loud while testing.
  install = { colorscheme = { "lain" } },
  checker = {
    enabled = true, -- check for plugin updates periodically
    notify = false, -- notify on update
  }, -- automatically check for plugin updates
  performance = {
    rtp = {
      -- disable some rtp plugins
      disabled_plugins = {
        "gzip",
        -- "matchit",
        -- "matchparen",
        -- 0.13's built-in dir buffer owns directories; netrw would race it.
        "netrwPlugin",
        "tarPlugin",
        "tohtml",
        "tutor",
        -- 0.13 renamed plugin/zipPlugin.vim to plugin/zip.lua.
        "zip",
        "zipPlugin",
      },
    },
  },
})
