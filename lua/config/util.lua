-- Utils
-- Shared helpers for the config modules and plugin specs.

--    Functions:
--      -> cwd                - real path of the current directory
--      -> root               - project root of a buffer, cached
--      -> git_root           - git toplevel above the project root
--      -> snapshot_options   - remember global option values
--      -> set_default        - set a local option unless a plugin set it
--      -> autoformat_enabled - buffer/global autoformat switch
--      -> is_available       - whether a plugin is declared
--      -> get_plugin_opts    - resolved opts of a plugin
--      -> new_maps           - empty mappings table, one per mode
--      -> set_mappings       - apply a mappings table, register groups
--      -> trigger_event      - fire a User event, replay buffer events
--      -> notify             - vim.notify with the config title
--      -> get_icon           - icon from config/icons.lua

local M = {}

--- Resolve symlinks and normalize a path.
--- @param path string|nil
--- @return string|nil
local function realpath(path)
  if not path or path == "" then return nil end
  return vim.fs.normalize(vim.uv.fs_realpath(path) or path)
end

--- Real path of the current working directory.
--- @return string
function M.cwd() return realpath(vim.uv.cwd()) or "" end

-- NOTE: per-buffer cache because lualine asks on every redraw.
local root_cache = {}
vim.api.nvim_create_autocmd(
  { "LspAttach", "BufWritePost", "DirChanged", "BufEnter" },
  {
    group = vim.api.nvim_create_augroup("config_util_root", { clear = true }),
    desc = "Invalidate the cached project root of a buffer",
    callback = function(ev) root_cache[ev.buf] = nil end,
  }
)

--- Find the project root of a buffer without the cache.
--- @param buf integer
--- @return string|nil
local function detect_root(buf)
  local bufpath = realpath(vim.api.nvim_buf_get_name(buf))
  if bufpath then
    local best
    for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
      local roots = { client.root_dir }
      for _, ws in ipairs(client.config.workspace_folders or {}) do
        roots[#roots + 1] = vim.uri_to_fname(ws.uri)
      end
      for _, r in ipairs(roots) do
        r = realpath(r)
        if
          r
          and (bufpath == r or bufpath:find(r .. "/", 1, true) == 1)
          and (not best or #r > #best)
        then
          best = r
        end
      end
    end
    if best then return best end
    local marker = vim.fs.root(bufpath, { ".git", "lua" })
    if marker then return realpath(marker) end
  end
  return realpath(vim.uv.cwd())
end

--- Project root: the deepest LSP workspace containing the buffer, then
--- the nearest .git or lua directory, then the cwd.
--- @param buf? integer buffer handle, 0 or nil for current
--- @return string
function M.root(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local root = root_cache[buf]
  if not root then
    root = detect_root(buf)
    root_cache[buf] = root
  end
  return root
end

--- Git toplevel above the project root, or the project root outside a
--- repository.
--- @param buf? integer buffer handle, 0 or nil for current
--- @return string
function M.git_root(buf)
  local root = M.root(buf)
  return vim.fs.root(root, ".git") or root
end

-- Global values right after options.lua; set_default compares to these.
M.global_options = {}

--- Remember the global values set_default compares against.
function M.snapshot_options()
  for _, name in ipairs({ "indentexpr", "foldmethod", "foldexpr" }) do
    M.global_options[name] = vim.o[name]
  end
end

local set_by_default = {}

--- Set a window/buffer-local option unless a plugin or ftplugin outside
--- $VIMRUNTIME already changed it.
--- @param option string option name
--- @param value any
--- @return boolean set true when the value was applied
function M.set_default(option, value)
  local l = vim.api.nvim_get_option_value(option, { scope = "local" })
  local g = M.global_options[option]
    or vim.api.nvim_get_option_value(option, { scope = "global" })
  set_by_default[option .. "=" .. tostring(value)] = true
  if l ~= g and not set_by_default[option .. "=" .. tostring(l)] then
    local sid =
      vim.api.nvim_get_option_info2(option, { scope = "local" }).last_set_sid
    local info = vim.fn.getscriptinfo({ sid = sid })[1]
    if
      not (info and vim.startswith(info.name, vim.fn.expand("$VIMRUNTIME")))
    then
      return false
    end
  end
  vim.api.nvim_set_option_value(option, value, { scope = "local" })
  return true
end

--- Whether format on save is on: vim.b.autoformat wins over
--- vim.g.autoformat, which defaults to on.
--- @param buf? integer buffer handle, 0 or nil for current
--- @return boolean
function M.autoformat_enabled(buf)
  buf = (buf == nil or buf == 0) and vim.api.nvim_get_current_buf() or buf
  local baf = vim.b[buf].autoformat
  if baf ~= nil then return baf end
  return vim.g.autoformat == nil or vim.g.autoformat
end

--- Whether a plugin is declared in the plugin spec.
--- @param name string plugin name, e.g. "gitsigns.nvim"
--- @return boolean
function M.is_available(name)
  local ok, config = pcall(require, "lazy.core.config")
  return ok and config.spec.plugins[name] ~= nil
end

--- Resolved opts of a plugin, {} when it is not declared.
--- @param name string plugin name
--- @return table
function M.get_plugin_opts(name)
  local ok, config = pcall(require, "lazy.core.config")
  local plugin = ok and config.spec.plugins[name]
  if not plugin then return {} end
  return require("lazy.core.plugin").values(plugin, "opts", false)
end

--- Empty mappings table with one subtable per mode.
--- @return table<string, table>
function M.new_maps()
  local maps = {}
  for _, mode in ipairs({ "n", "i", "v", "x", "s", "o", "t", "c" }) do
    maps[mode] = {}
  end
  return maps
end

--- Apply a mappings table. An entry is { rhs, desc = ..., <keymap
--- opts> }; an entry with only desc is a which-key group; false skips.
--- @param maps table<string, table> mode -> lhs -> entry
--- @param base? table keymap opts applied to every entry (e.g. buffer)
function M.set_mappings(maps, base)
  base = base or {}
  local groups = {}
  for mode, keys in pairs(maps) do
    for lhs, map in pairs(keys) do
      if map then
        local rhs = map[1]
        if rhs == nil then
          groups[#groups + 1] =
            { lhs, group = map.desc, mode = mode, buffer = base.buffer }
        else
          local opts = vim.tbl_extend("force", { silent = true }, base, map)
          opts[1] = nil
          vim.keymap.set(mode, lhs, rhs, opts)
        end
      end
    end
  end
  if #groups > 0 and M.is_available("which-key.nvim") then
    require("which-key").add(groups, { notify = false })
  end
end

--- Fire a User event. With a buffer, replay BufReadPre, BufReadPost and
--- FileType on it for the augroups the event handlers created, so
--- plugins loaded by the event still see the buffer that triggered it.
--- @param event string "User Name" or "Name"
--- @param buf? integer buffer handle
function M.trigger_event(event, buf)
  local pattern = event:gsub("^User ", "")
  local replay = { "BufReadPre", "BufReadPost", "FileType" }
  local before = {}
  if buf then
    for _, a in ipairs(vim.api.nvim_get_autocmds({ event = replay })) do
      if a.group then before[a.group] = true end
    end
  end
  vim.api.nvim_exec_autocmds("User", { pattern = pattern, modeline = false })
  if not buf or not vim.api.nvim_buf_is_valid(buf) then return end
  local fresh = {}
  for _, a in ipairs(vim.api.nvim_get_autocmds({ event = replay })) do
    if a.group and not before[a.group] then fresh[a.group] = true end
  end
  for _, ev in ipairs(replay) do
    for group in pairs(fresh) do
      if #vim.api.nvim_get_autocmds({ group = group, event = ev }) > 0 then
        vim.api.nvim_exec_autocmds(
          ev,
          { group = group, buffer = buf, modeline = false }
        )
      end
    end
  end
end

--- vim.notify with the config title; silent when
--- vim.g.notifications_enabled is false.
--- @param msg string
--- @param level? integer vim.log.levels value
function M.notify(msg, level)
  if vim.g.notifications_enabled == false then return end
  vim.notify(msg, level or vim.log.levels.INFO, { title = "Neovim" })
end

--- Icon from config/icons.lua, searched across its sections.
--- @param kind string icon name, e.g. "Error" or "Function"
--- @param padding? boolean append a space
--- @return string icon or "" when unknown
function M.get_icon(kind, padding)
  for _, section in pairs(require("config.icons").icons) do
    if type(section) == "table" and section[kind] then
      local icon = vim.trim(section[kind])
      return padding and icon .. " " or icon
    end
  end
  return ""
end

return M
