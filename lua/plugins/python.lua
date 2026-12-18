-- Python
-- Python debugging. Servers (basedpyright, ruff), tools and parsers live in
-- lsp.lua, format.lua, lint.lua and treesitter.lua; venv detection, the
-- venv picker and pydoc in config/python.lua. basedpyright is used over
-- pyright because it installs via pip with its own Node; this host has no
-- system node/npm.

--    Sections:
--      -> nvim-dap-python     [python debugging]

return {
  -- nvim-dap-python [python debugging]
  -- https://github.com/mfussenegger/nvim-dap-python
  {
    "mfussenegger/nvim-dap-python",
    ft = "python",
    dependencies = { "mfussenegger/nvim-dap" },
    config = function() require("dap-python").setup("debugpy") end,
  },
}
