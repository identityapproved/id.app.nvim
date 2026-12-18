-- Messages
-- Cmdline, messages and LSP docs UI. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/ui.lua (Apache-2.0, https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> noice.nvim          [cmdline + messages]

return {
  -- noice.nvim [cmdline + messages]
  -- https://github.com/folke/noice.nvim
  {
    "folke/noice.nvim",
    event = "User Deferred",
    dependencies = { "MunifTanjim/nui.nvim" },
    opts = {
      lsp = {
        override = {
          ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
          ["vim.lsp.util.stylize_markdown"] = true,
          ["cmp.entry.get_documentation"] = true,
        },
        signature = {
          enabled = false,
          auto_open = { enabled = false },
        },
      },
      routes = {
        {
          filter = {
            event = "msg_show",
            any = {
              { find = "%d+L, %d+B" },
              { find = "; after #%d+" },
              { find = "; before #%d+" },
            },
          },
          view = "mini",
        },
      },
      presets = {
        bottom_search = true,
        command_palette = true,
        long_message_to_split = true,
      },
      -- These views hardcode border.style = "rounded" and never consult
      -- 'winborder'; cmdline_popup is rounded again by the command_palette preset.
      views = {
        popup = { border = { style = "single" } },
        popupmenu = { border = { style = "single" } },
        cmdline_popup = { border = { style = "single" } },
        cmdline_input = { border = { style = "single" } },
        confirm = { border = { style = "single" } },
      },
    },
    config = function(_, opts)
      -- startup messages are noise once noice takes over
      if vim.o.filetype == "lazy" then vim.cmd([[messages clear]]) end
      require("noice").setup(opts)
    end,
  },
}
