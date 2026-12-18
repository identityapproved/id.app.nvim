-- Marks
-- Snacks picker over native marks (open buffers or project), kept from the
-- marks.nvim spec when the plugin was dropped.

--    Functions:
--      -> pick - pick a mark from open buffers or the project

local M = {}

--- @param path? string
--- @return string? absolute normalized path
local function normalize_path(path)
  if not path or path == "" then return nil end
  return vim.fs.normalize(vim.fn.fnamemodify(path, ":p"))
end

--- @param path? string
--- @param root? string
--- @return boolean
local function path_in_root(path, root)
  path = normalize_path(path)
  root = normalize_path(root)
  if not path or not root then return false end
  return path == root or vim.startswith(path, root .. "/")
end

--- @param mark? string
--- @return string name without the leading quote
local function mark_name(mark) return tostring(mark or ""):gsub("^'", "") end

--- File a getmarklist() item points at.
--- @param item table getmarklist() entry
--- @param bufnr? integer buffer the list came from
--- @return string?
local function mark_file(item, bufnr)
  if item.file and item.file ~= "" then return normalize_path(item.file) end
  local pos = item.pos or {}
  local item_buf = pos[1] and pos[1] > 0 and pos[1] or bufnr
  if item_buf and item_buf > 0 then
    return normalize_path(vim.api.nvim_buf_get_name(item_buf))
  end
end

--- Trimmed text of a line, from the buffer when loaded.
--- @param path? string
--- @param lnum? integer
--- @return string
local function line_text(path, lnum)
  if not path or not lnum or lnum < 1 then return "" end

  local bufnr = vim.fn.bufnr(path)
  if bufnr > 0 and vim.api.nvim_buf_is_loaded(bufnr) then
    return vim.trim(
      vim.api.nvim_buf_get_lines(bufnr, lnum - 1, lnum, false)[1] or ""
    )
  end

  local ok, lines = pcall(vim.fn.readfile, path, "", lnum)
  if not ok or not lines[lnum] then return "" end
  return vim.trim(lines[lnum])
end

--- Add the local marks of a buffer to entries.
--- @param bufnr integer
--- @param entries table[] picker items, appended to
--- @param seen table<string, true> dedup keys
--- @param root? string limit to files under it
local function collect_buffer_marks(bufnr, entries, seen, root)
  local ok, marks = pcall(vim.fn.getmarklist, bufnr)
  if not ok then return end

  for _, item in ipairs(marks) do
    local pos = item.pos or {}
    local lnum = pos[2] or 0
    local col = pos[3] or 0
    local file = mark_file(item, bufnr)
    local mark = mark_name(item.mark)
    if
      file
      and lnum > 0
      and mark:match("^[%a]$")
      and (not root or path_in_root(file, root))
    then
      local key = table.concat({ mark, file, lnum, col }, "\t")
      if not seen[key] then
        seen[key] = true
        table.insert(entries, {
          mark = mark,
          file = file,
          lnum = lnum,
          col = col,
          text = line_text(file, lnum),
        })
      end
    end
  end
end

--- Add the global marks to entries.
--- @param entries table[] picker items, appended to
--- @param seen table<string, true> dedup keys
--- @param root? string limit to files under it
local function collect_global_marks(entries, seen, root)
  local ok, marks = pcall(vim.fn.getmarklist)
  if not ok then return end

  for _, item in ipairs(marks) do
    local pos = item.pos or {}
    local lnum = pos[2] or 0
    local col = pos[3] or 0
    local file = mark_file(item)
    local mark = mark_name(item.mark)
    if
      file
      and lnum > 0
      and mark:match("^[%a]$")
      and (not root or path_in_root(file, root))
    then
      local key = table.concat({ mark, file, lnum, col }, "\t")
      if not seen[key] then
        seen[key] = true
        table.insert(entries, {
          mark = mark,
          file = file,
          lnum = lnum,
          col = col,
          text = line_text(file, lnum),
        })
      end
    end
  end
end

--- @param root? string limit to files under it
--- @return table[] picker items
local function collect_open_buffer_marks(root)
  local entries = {}
  local seen = {}

  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[bufnr].buflisted and vim.api.nvim_buf_is_loaded(bufnr) then
      collect_buffer_marks(bufnr, entries, seen, root)
    end
  end
  collect_global_marks(entries, seen, root)

  table.sort(entries, function(a, b)
    if a.file == b.file then
      if a.lnum == b.lnum then return a.mark < b.mark end
      return a.lnum < b.lnum
    end
    return a.file < b.file
  end)

  return entries
end

--- @return string
local function project_root() return require("config.util").root(0) end

--- @param path? string
--- @param root? string
--- @return string
local function relative_to_root(path, root)
  path = normalize_path(path)
  root = normalize_path(root)
  if not path or not root or not path_in_root(path, root) then
    return path or ""
  end
  return path == root and "." or path:sub(#root + 2)
end

--- Pick a mark and jump to it.
--- @param opts? { project?: boolean } project: global marks under the root too
function M.pick(opts)
  opts = opts or {}
  local root = opts.project and project_root() or nil
  local entries = collect_open_buffer_marks(root)
  if vim.tbl_isempty(entries) then
    vim.notify(
      opts.project and "No marks found in project"
        or "No marks found in open buffers",
      vim.log.levels.INFO
    )
    return
  end

  local items = {}
  for _, entry in ipairs(entries) do
    local file = root and relative_to_root(entry.file, root)
      or vim.fn.fnamemodify(entry.file, ":~")
    items[#items + 1] = {
      text = table.concat(
        { entry.mark, file, entry.lnum, entry.col, entry.text },
        " "
      ),
      mark = entry.mark,
      file = entry.file,
      pos = { entry.lnum, math.max(entry.col - 1, 0) },
      display_file = file,
      lnum = entry.lnum,
      col = entry.col,
      line = entry.text,
    }
  end

  Snacks.picker({
    title = opts.project and "Project Marks" or "Open Buffer Marks",
    source = opts.project and "marks_project" or "marks_open",
    items = items,
    format = function(item)
      return {
        { item.mark, "Identifier" },
        { "  " },
        {
          string.format("%s:%d:%d", item.display_file, item.lnum, item.col),
          "Directory",
        },
        { "  " },
        { item.line or "", "Comment" },
      }
    end,
    preview = function(ctx) Snacks.picker.preview.file(ctx) end,
    confirm = "jump",
    layout = {
      preset = "default",
    },
  })
end

vim.api.nvim_create_user_command(
  "MarksSnacksOpen",
  function() M.pick() end,
  { desc = "Pick marks from open buffers with Snacks" }
)
vim.api.nvim_create_user_command(
  "MarksSnacksProject",
  function() M.pick({ project = true }) end,
  { desc = "Pick marks from the current project with Snacks" }
)

return M
