-- Lint
-- Linters per filetype, run debounced on write, read and insert leave.
-- Every linter of the config is declared here. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/linting.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).
-- NOTE: no markdown linter: markdownlint-cli2 needs npm, which this host
-- lacks; mdformat (format.lua) fixes most of it. `vale` is the non-npm
-- option (linters_by_ft.markdown = { "vale" } plus a .vale.ini).

--    Sections:
--      -> nvim-lint           [linters + debounced runs]

local linters_by_ft = {
  fish = { "fish" },
  python = { "ruff" },
  -- shellcheck is a static binary: node-free shell linting
  sh = { "shellcheck" },
  bash = { "shellcheck" },
}
if vim.fn.executable("go") == 1 then linters_by_ft.go = { "golangcilint" } end

return {
  -- nvim-lint [linters + debounced runs]
  -- https://github.com/mfussenegger/nvim-lint
  {
    "mfussenegger/nvim-lint",
    event = { "BufReadPost", "BufNewFile", "BufWritePre" },
    opts = {
      events = { "BufWritePost", "BufReadPost", "InsertLeave" },
      linters_by_ft = linters_by_ft,
      -- name = table merges into the stock linter (prepend_args prepends
      -- to its args) and may carry condition(ctx); anything else replaces
      linters = {},
    },
    config = function(_, opts)
      local lint = require("lint")
      for name, linter in pairs(opts.linters) do
        if type(linter) == "table" and type(lint.linters[name]) == "table" then
          lint.linters[name] =
            vim.tbl_deep_extend("force", lint.linters[name], linter)
          if type(linter.prepend_args) == "table" then
            lint.linters[name].args = lint.linters[name].args or {}
            for i, arg in ipairs(linter.prepend_args) do
              table.insert(lint.linters[name].args, i, arg)
            end
          end
        else
          lint.linters[name] = linter
        end
      end
      lint.linters_by_ft = opts.linters_by_ft

      --- Run the linters of the current buffer that pass their condition.
      local function run()
        local names =
          vim.list_extend({}, lint._resolve_linter_by_ft(vim.bo.filetype))
        if #names == 0 then
          vim.list_extend(names, lint.linters_by_ft["_"] or {})
        end
        vim.list_extend(names, lint.linters_by_ft["*"] or {})
        local ctx = { filename = vim.api.nvim_buf_get_name(0) }
        ctx.dirname = vim.fn.fnamemodify(ctx.filename, ":h")
        names = vim.tbl_filter(function(name)
          local linter = lint.linters[name]
          if not linter then
            vim.notify(
              "Linter not found: " .. name,
              vim.log.levels.WARN,
              { title = "nvim-lint" }
            )
          end
          return linter
            and not (
              type(linter) == "table"
              and linter.condition
              and not linter.condition(ctx)
            )
        end, names)
        if #names > 0 then lint.try_lint(names) end
      end

      local timer = vim.uv.new_timer()
      vim.api.nvim_create_autocmd(opts.events, {
        group = vim.api.nvim_create_augroup("nvim-lint", { clear = true }),
        desc = "Lint the buffer, debounced",
        callback = function() timer:start(100, 0, vim.schedule_wrap(run)) end,
      })
    end,
  },
}
