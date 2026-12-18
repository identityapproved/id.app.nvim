-- Completion
-- Completion menu, snippets and Lua API completion. Adapted from LazyVim
-- 16.0.3 extras/coding/blink.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim). Snippets: blink's default preset
-- (vim.snippet + friendly-snippets) also reads stdpath("config")/snippets,
-- so no snippet engine plugin is needed.

--    Sections:
--      -> blink.cmp           [completion + snippets]
--      -> lazydev.nvim        [lua api completion]

return {
  -- blink.cmp [completion + snippets]
  -- https://github.com/saghen/blink.cmp
  {
    "saghen/blink.cmp",
    version = "*",
    dependencies = { "rafamadriz/friendly-snippets" },
    event = { "InsertEnter", "CmdlineEnter" },
    opts = {
      snippets = { preset = "default" },
      appearance = {
        use_nvim_cmp_as_default = false,
        nerd_font_variant = "mono",
        kind_icons = require("config.icons").icons.kinds,
      },
      completion = {
        accept = { auto_brackets = { enabled = true } },
        menu = { draw = { treesitter = { "lsp" } } },
        documentation = { auto_show = true, auto_show_delay_ms = 200 },
        ghost_text = { enabled = true },
        -- NOTE: minuet is manual-only on this CPU; prefetching would warm
        -- it in the background.
        trigger = { prefetch_on_insert = false },
      },
      sources = {
        -- minuet stays out of the defaults: that keeps it manual
        default = { "lsp", "path", "snippets", "buffer" },
        per_filetype = {
          lua = { inherit_defaults = true, "lazydev" },
        },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100,
          },
          minuet = {
            name = "minuet",
            module = "minuet.blink",
            async = true,
            -- a cold model load plus generation exceeds the default cutoff
            timeout_ms = 30000,
            score_offset = 100,
          },
        },
      },
      cmdline = {
        enabled = true,
        keymap = {
          preset = "cmdline",
          ["<Right>"] = false,
          ["<Left>"] = false,
        },
        completion = {
          list = { selection = { preselect = false } },
          menu = {
            auto_show = function() return vim.fn.getcmdtype() == ":" end,
          },
          ghost_text = { enabled = true },
        },
      },
      keymap = {
        preset = "enter",
        ["<C-y>"] = { "select_and_accept" },
        -- manual minuet: show the menu with only minuet in it
        ["<A-y>"] = {
          function(cmp) cmp.show({ providers = { "minuet" } }) end,
        },
      },
    },
  },

  -- lazydev.nvim [lua api completion]
  -- https://github.com/folke/lazydev.nvim
  {
    "folke/lazydev.nvim",
    ft = "lua",
    cmd = "LazyDev",
    opts = {
      library = {
        { path = "${3rd}/luv/library", words = { "vim%.uv" } },
        { path = "snacks.nvim", words = { "Snacks" } },
        { path = "nvim-lspconfig", words = { "lspconfig.settings" } },
      },
    },
  },
}
