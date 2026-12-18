-- Taskwarrior
-- Capture a Taskwarrior task annotated with the current file and line,
-- in the bare-path form __twopen opens.

--    Functions:
--      -> add_task - prompt for a task and annotate it with file:line

local M = {}

--- Run `task` with args.
--- @param args string[]
--- @return boolean ok
--- @return string output stdout and stderr, trimmed
local function task(args)
  local res =
    vim.system(vim.list_extend({ "task" }, args), { text = true }):wait()
  return res.code == 0, vim.trim((res.stdout or "") .. (res.stderr or ""))
end

--- Same form __twopen expects: a ~/ path for files under $HOME.
--- @param path string absolute path
--- @return string
local function home_path(path)
  local home = vim.fs.normalize(vim.env.HOME)
  if path:sub(1, #home + 1) == home .. "/" then
    return "~" .. path:sub(#home + 1)
  end
  return path
end

--- Add a Taskwarrior task annotated with current file and line
function M.add_task()
  local file = vim.api.nvim_buf_get_name(0)
  local line = vim.fn.line(".")
  local desc = vim.fn.input("Task description: ")
  if desc == "" then
    vim.notify("Task creation cancelled.", vim.log.levels.INFO)
    return
  end

  -- argv, no shell: the description may carry quotes, $() or backticks.
  local ok, out = task({ "rc.verbose=new-uuid", "add", desc })
  local uuid = ok and out:match("(%x+%-%x+%-%x+%-%x+%-%x+)")
  if not uuid then
    vim.notify("task add failed:\n" .. out, vim.log.levels.ERROR)
    return
  end
  if file == "" then
    vim.notify(
      "Task " .. uuid:sub(1, 8) .. " added (no file to annotate)",
      vim.log.levels.INFO
    )
    return
  end

  local annotation =
    string.format("%s:%d", home_path(vim.fs.normalize(file)), line)
  ok, out = task({ uuid, "annotate", annotation })
  if ok then
    vim.notify(
      string.format("Task %s annotated with %s", uuid:sub(1, 8), annotation),
      vim.log.levels.INFO
    )
  else
    vim.notify("Failed to annotate task:\n" .. out, vim.log.levels.ERROR)
  end
end

return M
