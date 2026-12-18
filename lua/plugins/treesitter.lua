-- Treesitter
-- Parsers, highlighting, folds, indent and textobject moves. Every parser
-- of the config is listed here. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/treesitter.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> nvim-treesitter               [parsers + per-buffer features]
--      -> nvim-treesitter-textobjects   [textobject moves]

local parsers = {
  "bash",
  "c",
  "diff",
  "html",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "luap",
  "markdown",
  "markdown_inline",
  "printf",
  "python",
  "query",
  "regex",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
  -- python
  "ninja",
  "rst",
  -- rust
  "rust",
  "ron",
  -- shared with the agent harnesses
  "zig",
  "wgsl",
}
if vim.fn.executable("go") == 1 then
  vim.list_extend(parsers, { "go", "gomod", "gowork", "gosum" })
end

return {
  -- nvim-treesitter [parsers + per-buffer features]
  -- https://github.com/nvim-treesitter/nvim-treesitter
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    version = false,
    build = ":TSUpdate",
    event = { "BufReadPost", "BufNewFile", "BufWritePre", "User Deferred" },
    cmd = { "TSUpdate", "TSInstall", "TSLog", "TSUninstall" },
    init = function()
      -- ebuilds and eclasses are bash
      vim.treesitter.language.register("bash", { "ebuild", "eclass" })
    end,
    opts = {
      indent = { enable = true },
      highlight = { enable = true },
      folds = { enable = true },
      ensure_installed = parsers,
    },
    config = function(_, opts)
      local util = require("config.util")
      local ts = require("config.treesitter")
      local TS = require("nvim-treesitter")
      TS.setup(opts)
      ts.refresh_installed()

      local missing = vim.tbl_filter(
        function(lang) return not ts.is_installed(lang) end,
        opts.ensure_installed or {}
      )
      if #missing > 0 then
        TS.install(missing, { summary = true }):await(ts.refresh_installed)
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup(
          "config_treesitter",
          { clear = true }
        ),
        desc = "Start treesitter highlight, indent and folds",
        callback = function(ev)
          local ft = ev.match
          if not ts.have(ft) then return end
          local lang = vim.treesitter.language.get_lang(ft)
          local function enabled(feat, query)
            local f = opts[feat] or {}
            return f.enable ~= false
              and not (type(f.disable) == "table" and vim.tbl_contains(
                f.disable,
                lang
              ))
              and ts.have(ft, query)
          end
          if enabled("highlight", "highlights") then
            pcall(vim.treesitter.start, ev.buf)
          end
          if enabled("indent", "indents") then
            util.set_default(
              "indentexpr",
              "v:lua.require'config.treesitter'.indentexpr()"
            )
          end
          if
            enabled("folds", "folds")
            and util.set_default("foldmethod", "expr")
          then
            util.set_default(
              "foldexpr",
              "v:lua.require'config.treesitter'.foldexpr()"
            )
          end
        end,
      })
    end,
  },

  -- nvim-treesitter-textobjects [textobject moves]
  -- https://github.com/nvim-treesitter/nvim-treesitter-textobjects
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "User Deferred",
    opts = { move = { enable = true, set_jumps = true } },
    config = function(_, opts)
      require("nvim-treesitter-textobjects").setup(opts)
      local ts = require("config.treesitter")

      --- Map the move keys when the buffer's parser has textobjects.
      --- @param buf integer
      local function attach(buf)
        if ts.have(vim.bo[buf].filetype, "textobjects") then
          require("config.keymaps").apply_textobject_mappings(buf)
        end
      end

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup(
          "config_treesitter_textobjects",
          { clear = true }
        ),
        desc = "Map textobject moves for the buffer",
        callback = function(ev) attach(ev.buf) end,
      })
      vim.tbl_map(attach, vim.api.nvim_list_bufs())
    end,
  },
}
