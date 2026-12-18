-- Init
-- Entry point: leaders, guarded module loading and load order.

--    Sections:
--      -> loader
--      -> load order

vim.loader.enable()

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- loader ------------------------------------------------------------------

--- Require a config module, reporting failures instead of aborting.
--- @param name string module name under lua/config
local function load_source(name)
  local ok, err = pcall(require, "config." .. name)
  if not ok then
    vim.api.nvim_echo(
      { { "Failed to load config." .. name .. "\n\n" .. err } },
      true,
      { err = true }
    )
  end
end

-- load order --------------------------------------------------------------
load_source("options")
require("config.util").snapshot_options()

-- NOTE: clipboard provider detection is slow; enable it once the UI is up.
local clipboard = vim.o.clipboard
vim.o.clipboard = ""

load_source("lazy")
load_source("autocmds")

vim.api.nvim_create_autocmd("User", {
  pattern = "Deferred",
  once = true,
  desc = "Load keymaps and restore the clipboard after startup",
  callback = function()
    load_source("keymaps")
    vim.o.clipboard = clipboard
  end,
})
