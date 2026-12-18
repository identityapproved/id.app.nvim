-- Git
-- Git signs in the gutter and hunk actions. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/editor.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> gitsigns.nvim       [git hunks]

return {
  -- gitsigns.nvim [git hunks]
  -- https://github.com/lewis6991/gitsigns.nvim
  {
    "lewis6991/gitsigns.nvim",
    event = "User GitFile",
    opts = {
      signs = {
        add = { text = "\u{258e}" },
        change = { text = "\u{258e}" },
        delete = { text = "\u{f0da}" },
        topdelete = { text = "\u{f0da}" },
        changedelete = { text = "\u{258e}" },
        untracked = { text = "\u{258e}" },
      },
      signs_staged = {
        add = { text = "\u{258e}" },
        change = { text = "\u{258e}" },
        delete = { text = "\u{f0da}" },
        topdelete = { text = "\u{f0da}" },
        changedelete = { text = "\u{258e}" },
      },
      on_attach = function(buffer)
        require("config.keymaps").apply_gitsigns_mappings(buffer)
      end,
    },
  },
}
