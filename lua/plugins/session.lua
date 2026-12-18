-- Session
-- Per-directory sessions saved on exit.

--    Sections:
--      -> persistence.nvim    [sessions]

return {
  -- persistence.nvim [sessions]
  -- https://github.com/folke/persistence.nvim
  {
    "folke/persistence.nvim",
    event = "BufReadPre",
    opts = {},
  },
}
