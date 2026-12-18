-- Markdown
-- Markdown editing helpers and inline images. Formatting (mdformat) lives
-- in format.lua; link, template and typography helpers in lua/config/.

--    Sections:
--      -> markdown-plus.nvim  [lists, tables, links, callouts]
--      -> image.nvim          [inline images]

return {
  -- markdown-plus.nvim [lists, tables, links, callouts]
  -- https://github.com/yousefhadder/markdown-plus.nvim
  {
    "yousefhadder/markdown-plus.nvim",
    ft = "markdown",
    config = function()
      require("markdown-plus").setup({
        enabled = true,
        features = {
          list_management = false,
          text_formatting = true,
          headers_toc = true,
          links = true,
          images = true,
          quotes = true,
          callouts = true,
          code_block = true,
          table = true,
          footnotes = true,
        },
        footnotes = {
          section_header = "Footnotes",
          confirm_delete = true,
        },
        keymaps = {
          enabled = true,
        },
        toc = {
          initial_depth = 2,
        },
        callouts = {
          default_type = "NOTE",
          custom_types = {},
        },
        table = {
          auto_format = true,
          default_alignment = "left",
          confirm_destructive = true,
          keymaps = {
            enabled = true,
            prefix = "<leader>t",
            insert_mode_navigation = true,
          },
        },
        filetypes = { "markdown" },
      })
    end,
  },

  -- image.nvim [inline images]
  -- https://github.com/3rd/image.nvim
  -- NOTE: disabled inside tmux, where the kitty protocol does not pass.
  {
    "3rd/image.nvim",
    -- NOTE: no rockspec build: the magick rock only serves magick_rock,
    -- and the default processor is magick_cli.
    build = false,
    ft = { "markdown" },
    enabled = function() return vim.env.TMUX == nil end,
    opts = {
      backend = "kitty",
      integrations = {
        markdown = {
          enabled = true,
          clear_in_insert_mode = false,
          download_remote_images = true,
          only_render_image_at_cursor = false,
          floating = true,
        },
      },
      kitty_method = "normal",
    },
  },
}
