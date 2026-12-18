-- Practice
-- Codewars kata from the local fork (~/github/codewars.nvim), which routes
-- pickers through vim.ui.select. One-time auth: `:CW cookie` with
-- CSRF-TOKEN and _session_id.

--    Sections:
--      -> codewars.nvim       [kata]

local function quiet_signs(kata)
  local buf = kata.bufnr
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then return end
  vim.b[buf].codewars_nosigns = true
  vim.diagnostic.hide(nil, buf)
  vim.schedule(function()
    pcall(function() require("gitsigns").detach(buf) end)
  end)
end

return {
  -- codewars.nvim [kata]
  -- https://github.com/prosk-sudo/codewars.nvim
  {
    "prosk-sudo/codewars.nvim",
    dir = "~/github/codewars.nvim",
    -- not lazy: standalone mode (`nvim codewars.nvim`) needs it at startup
    lazy = false,
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
    },
    init = function()
      -- diagnostics keep showing as virtual text; only the signs are skipped
      local signs = vim.diagnostic.handlers.signs
      vim.diagnostic.handlers.signs = {
        show = function(ns, bufnr, diagnostics, o)
          if vim.b[bufnr].codewars_nosigns then return end
          signs.show(ns, bufnr, diagnostics, o)
        end,
        hide = signs.hide,
      }
    end,
    opts = {
      hooks = { kata_enter = { quiet_signs } },
      picker = { provider = "select" },
      -- solutions land in kyukata, one folder per language: python/<slug>.py
      storage = {
        home = "~/github/kyukata",
        path = function(ctx)
          return ("%s/%s.%s"):format(ctx.lang, ctx.slug, ctx.ext)
        end,
      },
    },
  },
}
