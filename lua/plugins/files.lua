-- Files
-- File manager in a float.

--    Sections:
--      -> yazi.nvim           [file manager]

return {
  -- yazi.nvim [file manager]
  -- https://github.com/mikavilpas/yazi.nvim
  {
    "mikavilpas/yazi.nvim",
    event = "User Deferred",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = {},
  },
}
