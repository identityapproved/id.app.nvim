-- Theme
-- Colorscheme and inline color codes.

--    Sections:
--      -> lain.nvim           [colorscheme]
--      -> nvim-colorizer.lua  [color codes]

return {
  -- lain.nvim [colorscheme]
  -- https://github.com/identityapproved/lain.nvim
  -- NOTE: `dev` in config/lazy.lua uses the ~/github checkout when it
  -- exists and clones the repo otherwise.
  {
    "identityapproved/lain.nvim",
    -- NOTE: eager so the colorscheme is set before the first redraw.
    lazy = false,
    priority = 1000,
    -- lain.load() falls back to its own defaults, so no setup() call is needed.
    config = function()
      local ok, err = pcall(vim.cmd.colorscheme, "lain")
      if not ok then
        vim.notify("lain: " .. err, vim.log.levels.ERROR)
        vim.cmd.colorscheme("habamax")
      end
    end,
  },

  -- nvim-colorizer.lua [color codes]
  -- https://github.com/norcalli/nvim-colorizer.lua
  -- NOTE: scoped to filetypes with color literals, not "*": a hex scanner
  -- on every buffer costs this laptop on every file.
  {
    "norcalli/nvim-colorizer.lua",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
      require("colorizer").setup({
        "css",
        "scss",
        "html",
        "lua", -- colorscheme work under ~/github/lain.nvim
        "toml",
        "json",
        "jsonc",
        "yaml",
        "conf",
        "dosini",
        "kitty",
        "xdefaults",
      })

      -- setup() only registers the filetypes; attaching is per buffer, so the
      -- size guard belongs here. Runs after colorizer's own FileType autocmd.
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup(
          "custom_colorizer_bigfile",
          { clear = true }
        ),
        callback = function(args)
          if require("config.bigfile").is_big_file(args.buf) then
            pcall(require("colorizer").detach_from_buffer, args.buf)
          end
        end,
      })
    end,
  },
}
