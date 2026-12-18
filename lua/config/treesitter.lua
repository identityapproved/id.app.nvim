-- Treesitter
-- Parser and query checks, and the fold/indent expressions set per buffer.
-- Adapted from LazyVim 16.0.3 lua/lazyvim/util/treesitter.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Functions:
--      -> refresh_installed - re-read the installed parser list
--      -> is_installed      - parser installed
--      -> have              - parser (and query) present for a filetype
--      -> foldexpr          - treesitter folds when the query exists
--      -> indentexpr        - treesitter indent when the query exists

local M = {}

local installed, queries = nil, {}

--- Re-read the installed parser list and drop the query cache.
function M.refresh_installed()
  installed, queries = {}, {}
  for _, lang in ipairs(require("nvim-treesitter").get_installed("parsers")) do
    installed[lang] = true
  end
end

--- Whether a parser is installed.
--- @param lang string parser name
--- @return boolean
function M.is_installed(lang) return (installed or {})[lang] == true end

--- Whether a parser is installed for a filetype, and the query too when
--- given.
--- @param ft string filetype
--- @param query? string query name, e.g. "folds"
--- @return boolean
function M.have(ft, query)
  local lang = vim.treesitter.language.get_lang(ft)
  if not lang or not (installed or {})[lang] then return false end
  if query then
    local key = lang .. ":" .. query
    if queries[key] == nil then
      queries[key] = vim.treesitter.query.get(lang, query) ~= nil
    end
    return queries[key]
  end
  return true
end

--- Fold expression: treesitter folds when the filetype has a folds query.
--- @return string|integer
function M.foldexpr()
  return M.have(vim.bo.filetype, "folds") and vim.treesitter.foldexpr() or "0"
end

--- Indent expression: treesitter indent when the filetype has an indents
--- query.
--- @return integer
function M.indentexpr()
  return M.have(vim.bo.filetype, "indents")
      and require("nvim-treesitter").indentexpr()
    or -1
end

return M
