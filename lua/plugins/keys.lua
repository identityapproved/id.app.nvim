-- Keys
-- Key hints. Groups come from desc-only entries in config/keymaps.lua;
-- only groups that need which-key features (expand, proxy) stay here.

--    Sections:
--      -> which-key.nvim      [key hints]

return {
  -- which-key.nvim [key hints]
  -- https://github.com/folke/which-key.nvim
  {
    "folke/which-key.nvim",
    event = "User Deferred",
    opts = {
      preset = "helix",
      -- helix carries border = "rounded" and which-key ignores 'winborder'
      win = { border = "single" },
      spec = {
        {
          mode = { "n", "x" },
          {
            "<leader>b",
            group = "buffer",
            expand = function()
              return require("which-key.extras").expand.buf()
            end,
          },
          {
            "<leader>w",
            group = "windows",
            proxy = "<c-w>",
            expand = function()
              return require("which-key.extras").expand.win()
            end,
          },
          { "gx", desc = "Open with system app" },
        },
      },
    },
  },
}
