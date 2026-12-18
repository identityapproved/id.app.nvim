-- Go
-- Go debugging. gopls, tools, formatters, linters and parsers live in the
-- core files, all guarded the same way.
-- NOTE: Mason builds gopls, goimports, gofumpt and delve with `go install`;
-- without a Go toolchain every install fails, so nothing Go-related is
-- declared unless `go` is in PATH.

--    Sections:
--      -> nvim-dap-go         [go debugging]

if vim.fn.executable("go") == 0 then return {} end

return {
  -- nvim-dap-go [go debugging]
  -- https://github.com/leoluz/nvim-dap-go
  {
    "leoluz/nvim-dap-go",
    ft = "go",
    dependencies = { "mfussenegger/nvim-dap" },
    opts = {},
  },
}
