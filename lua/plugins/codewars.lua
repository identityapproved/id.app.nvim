-- Codewars kata in nvim, from the local fork (~/github/codewars.nvim) that
-- routes pickers through vim.ui.select, so they open in snacks.picker; telescope
-- stays disabled. One-time auth: `:CW cookie` with CSRF-TOKEN and _session_id.

-- Workaround: Void's nvim 0.12.6 (assertions on) aborts in
-- buf_signcols_count_range while editing kata buffers; keep signs out of them.
local function quiet_signs(kata)
  local buf = kata.bufnr
  if not (buf and vim.api.nvim_buf_is_valid(buf)) then
    return
  end
  vim.b[buf].codewars_nosigns = true
  vim.diagnostic.hide(nil, buf)
  vim.schedule(function()
    pcall(function()
      require("gitsigns").detach(buf)
    end)
  end)
end

return {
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
        if vim.b[bufnr].codewars_nosigns then
          return
        end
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
  keys = {
    { "<leader>C", "", desc = "+codewars" },
    { "<leader>Cf", "<cmd>CW focus<cr>", desc = "Today's focus" },
    { "<leader>Cl", "<cmd>CW list<cr>", desc = "List kata" },
    { "<leader>Ct", "<cmd>CW test<cr>", desc = "Test" },
    { "<leader>Ca", "<cmd>CW attempt<cr>", desc = "Attempt" },
    { "<leader>Cs", "<cmd>CW submit<cr>", desc = "Submit" },
    { "<leader>Cd", "<cmd>CW doctor<cr>", desc = "Doctor" },
  },
}
