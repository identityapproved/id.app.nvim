-- Build
-- Build/run/test front end: compiler.nvim derives the options per
-- language, overseer runs the tasks.
-- NOTE: compiler.nvim's picker hardcodes telescope, which is not used
-- here; config/compiler.lua reimplements it over fzf-lua and overrides
-- :CompilerOpen. Bound under <leader>r because <leader>m holds marks.

--    Sections:
--      -> compiler.nvim       [compiler]
--      -> overseer.nvim       [task runner]

return {
  -- compiler.nvim [compiler]
  -- https://github.com/Zeioth/compiler.nvim
  {
    "zeioth/compiler.nvim",
    cmd = {
      "CompilerOpen",
      "CompilerToggleResults",
      "CompilerRedo",
      "CompilerStop",
    },
    dependencies = { "stevearc/overseer.nvim", "ibhagwan/fzf-lua" },
    config = function(_, opts)
      -- setup() registers the commands and the overseer "default_extended"
      -- component alias every language backend builds its tasks with, so it has
      -- to run. Our CompilerOpen replaces its telescope-bound one afterwards.
      require("compiler").setup(opts)
      require("config.compiler").setup()
    end,
    opts = {},
  },

  -- overseer.nvim [task runner]
  -- https://github.com/stevearc/overseer.nvim
  {
    "stevearc/overseer.nvim",
    cmd = { "OverseerRun", "OverseerToggle", "OverseerInfo" },
    opts = {
      task_list = {
        direction = "bottom",
        min_height = 25,
        max_height = 25,
        default_detail = 1,
      },
    },
  },
}
