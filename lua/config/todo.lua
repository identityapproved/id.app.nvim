-- Todo
-- Native replacement for todo-comments.nvim: jumps and fzf-lua searches.
-- Highlighting comes from the treesitter `comment` parser (@comment.todo,
-- .note, .warning, .error, styled by lain).

--    Functions:
--      -> jump - jump to the next or previous todo comment
--      -> grep - fzf-lua grep for todo comments in the project

local M = {}

local all = {
  "TODO",
  "FIX",
  "FIXME",
  "BUG",
  "HACK",
  "WARN",
  "WARNING",
  "XXX",
  "PERF",
  "NOTE",
  "INFO",
  "TEST",
}
local urgent = { "TODO", "FIX", "FIXME" }

--- Jump to the next or previous todo comment, wrapping.
--- @param forward boolean
function M.jump(forward)
  local pattern = [[\v<(]] .. table.concat(all, "|") .. [[)\s*:]]
  if vim.fn.search(pattern, forward and "w" or "bw") == 0 then
    vim.notify("no todo comments", vim.log.levels.INFO)
  end
end

--- Grep todo comments under the project root.
--- @param only_urgent? boolean TODO/FIX/FIXME only
function M.grep(only_urgent)
  local words = only_urgent and urgent or all
  require("fzf-lua").grep({
    search = [[\b(]] .. table.concat(words, "|") .. [[)\s*:]],
    no_esc = true,
    cwd = require("config.util").root(),
  })
end

return M
