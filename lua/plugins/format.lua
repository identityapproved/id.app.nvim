-- Format
-- Formatters per filetype and format on save. Every formatter of the
-- config is declared here. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/formatting.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> formatters          [per filetype, custom]
--      -> conform.nvim        [format engine]

-- formatters --------------------------------------------------------------

-- NOTE: bare mdformat reads YAML frontmatter as a setext heading and
-- destroys it; it runs from a dedicated venv with mdformat-frontmatter
-- and mdformat-gfm, pinned by path so a Mason update cannot swap in the
-- plugin-less binary. Without the venv conform skips markdown. Setup
-- (network, by hand):
--   python3 -m venv ~/.local/share/nvim/tools/mdformat
--   ~/.local/share/nvim/tools/mdformat/bin/python -m pip install \
--     mdformat mdformat-frontmatter mdformat-gfm
local mdformat_bin =
  vim.fn.expand("$HOME/.local/share/nvim/tools/mdformat/bin/mdformat")

local formatters_by_ft = {
  lua = { "stylua" },
  fish = { "fish_indent" },
  sh = { "shfmt" },
  python = { "isort", "black" },
  c = { "clang_format" },
  markdown = { "mdformat", "hr_dashes" },
  ["markdown.mdx"] = { "mdformat", "hr_dashes" },
}
if vim.fn.executable("go") == 1 then
  formatters_by_ft.go = { "goimports", "gofumpt" }
end

local formatters = {
  injected = { options = { ignore_errors = true } },
  mdformat = { command = mdformat_bin },
  -- mdformat writes thematic breaks as 70 underscores; turn exactly that
  -- line back into `---`
  hr_dashes = {
    format = function(_, _, lines, callback)
      local hr = string.rep("_", 70)
      local out = {}
      for i, line in ipairs(lines) do
        out[i] = (line == hr) and "---" or line
      end
      callback(nil, out)
    end,
  },
}

-- NOTE: the system LLVM precedes Mason on PATH; name Mason's clang-format
-- once it exists.
local mason_clang_format =
  vim.fn.expand("$HOME/.local/share/nvim/mason/bin/clang-format")
if vim.fn.executable(mason_clang_format) == 1 then
  formatters.clang_format = { command = mason_clang_format }
end

return {
  -- conform.nvim [format engine]
  -- https://github.com/stevearc/conform.nvim
  {
    "stevearc/conform.nvim",
    dependencies = { "mason-org/mason.nvim" },
    event = "BufWritePre",
    cmd = "ConformInfo",
    opts = {
      default_format_opts = {
        timeout_ms = 3000,
        async = false,
        quiet = false,
        -- LSP formatting when no conform formatter is set for the filetype
        lsp_format = "fallback",
      },
      -- off per buffer or globally with <leader>uF / <leader>uf
      format_on_save = function(buf)
        if require("config.util").autoformat_enabled(buf) then return {} end
      end,
      formatters_by_ft = formatters_by_ft,
      formatters = formatters,
    },
  },
}
