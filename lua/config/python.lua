-- Python
-- Venv detection and switching, and pydoc lookup through the venv.

--    Functions:
--      -> root          - python project root of a buffer
--      -> venv_python   - interpreter for a project root
--      -> pick_venv     - fzf picker that activates a venv
--      -> pydoc         - pydoc for a name, shown in a side window

local M = {}

M.root_markers = {
  "pyproject.toml",
  "setup.py",
  "setup.cfg",
  "requirements.txt",
  "pyrightconfig.json",
  ".git",
}

local venv_names = { ".venv", "venv", ".env", "env" }

-- Set by pick_venv; wins over detection.
local selected_venv

--- Python project root of a buffer, or the cwd.
--- @param buf? integer buffer handle, 0 for current
--- @return string
function M.root(buf)
  return vim.fs.root(buf or 0, M.root_markers) or vim.fn.getcwd()
end

--- Interpreter for a project root, so the LSP sees installed packages
--- even when the venv is named ".env" instead of ".venv".
--- @param root? string project root, the cwd when nil
--- @return string
function M.venv_python(root)
  if selected_venv then return selected_venv .. "/bin/python" end
  root = root or vim.fn.getcwd()
  for _, name in ipairs(venv_names) do
    local py = root .. "/" .. name .. "/bin/python"
    if vim.fn.executable(py) == 1 then return py end
  end
  local active = vim.env.VIRTUAL_ENV
  if active and vim.fn.executable(active .. "/bin/python") == 1 then
    return active .. "/bin/python"
  end
  local py3 = vim.fn.exepath("python3")
  return py3 ~= "" and py3 or "python3"
end

--- Activate a venv for this session: env for :! and terminals, and the
--- new interpreter pushed to running basedpyright clients.
--- @param dir string venv directory
local function activate_venv(dir)
  local old = vim.env.VIRTUAL_ENV
  local path = vim.env.PATH
  if old and old ~= "" then
    path = (":" .. path .. ":")
      :gsub(":" .. vim.pesc(old .. "/bin") .. ":", ":")
      :sub(2, -2)
  end
  vim.env.VIRTUAL_ENV = dir
  vim.env.PATH = dir .. "/bin:" .. path
  selected_venv = dir
  for _, client in ipairs(vim.lsp.get_clients({ name = "basedpyright" })) do
    client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
      python = { pythonPath = dir .. "/bin/python" },
    })
    client:notify(
      "workspace/didChangeConfiguration",
      { settings = client.settings }
    )
  end
  vim.notify("venv: " .. vim.fn.fnamemodify(dir, ":~"))
end

--- Pick a venv of the project or ~/.virtualenvs with fzf-lua and
--- activate it.
function M.pick_venv()
  local root = M.root(0)
  local dirs = {}
  for _, name in ipairs(venv_names) do
    dirs[#dirs + 1] = root .. "/" .. name
  end
  vim.list_extend(
    dirs,
    vim.fn.glob(vim.fn.expand("~/.virtualenvs") .. "/*", true, true)
  )
  if vim.env.VIRTUAL_ENV then dirs[#dirs + 1] = vim.env.VIRTUAL_ENV end
  local items, by_label = {}, {}
  for _, dir in ipairs(dirs) do
    dir = vim.fs.normalize(dir)
    local label = vim.fn.fnamemodify(dir, ":~")
    if
      not by_label[label] and vim.fn.executable(dir .. "/bin/python") == 1
    then
      by_label[label] = dir
      items[#items + 1] = label
    end
  end
  if #items == 0 then
    vim.notify(
      "no venv under "
        .. vim.fn.fnamemodify(root, ":~")
        .. " or ~/.virtualenvs",
      vim.log.levels.WARN
    )
    return
  end
  require("fzf-lua").fzf_exec(items, {
    prompt = "venv> ",
    actions = {
      default = function(sel)
        if sel and sel[1] then activate_venv(by_label[sel[1]]) end
      end,
    },
  })
end

--- Prompt for a name (default: word under cursor) and show
--- `python -m pydoc <name>` through the project venv in a side window,
--- so third-party packages devdocs lacks are covered too.
function M.pydoc()
  vim.ui.input(
    { prompt = "Pydoc: ", default = vim.fn.expand("<cword>") },
    function(target)
      if not target or target == "" then return end
      local res = vim
        .system({ M.venv_python(M.root(0)), "-m", "pydoc", target }, { text = true })
        :wait()
      local text = res.code == 0 and res.stdout or res.stderr
      if not text or text == "" then
        text = "No documentation found for '" .. target .. "'"
      end
      Snacks.win({
        title = " pydoc: " .. target .. " ",
        text = text,
        position = "right",
        width = 0.45,
        enter = true,
        wo = { wrap = false, cursorline = false },
      })
    end
  )
end

return M
