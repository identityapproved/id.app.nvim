-- Motion
-- Jumping around buffers and between nvim and tmux panes.

--    Sections:
--      -> flash.nvim          [labelled jumps]
--      -> vim-tmux-navigator  [nvim/tmux pane moves]

return {
  -- flash.nvim [labelled jumps]
  -- https://github.com/folke/flash.nvim
  {
    "folke/flash.nvim",
    enabled = true,
    event = "User Deferred",
    ---@type Flash.Config
    opts = {},
  },

  -- vim-tmux-navigator [nvim/tmux pane moves]
  -- https://github.com/christoomey/vim-tmux-navigator
  {
    "christoomey/vim-tmux-navigator",
    cmd = {
      "TmuxNavigateLeft",
      "TmuxNavigateDown",
      "TmuxNavigateUp",
      "TmuxNavigateRight",
      "TmuxNavigatePrevious",
    },
  },
}
