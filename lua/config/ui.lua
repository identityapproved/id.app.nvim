-- UI toggles
-- Functions behind the <leader>u keys. Each flips one state, applies it
-- and reports it. Replaces the Snacks.toggle maps (same state logic).

--    Functions:
--      -> toggle_autoformat         - format on save, global
--      -> toggle_buffer_autoformat  - format on save, buffer
--      -> toggle_spell              - spell checking
--      -> toggle_wrap               - line wrap
--      -> toggle_relativenumber     - relative numbers
--      -> toggle_line_numbers       - all line numbers
--      -> toggle_diagnostics        - diagnostics
--      -> toggle_conceal            - conceallevel
--      -> toggle_tabline            - showtabline
--      -> toggle_buffer_syntax      - treesitter highlight
--      -> toggle_background         - dark/light background
--      -> toggle_inlay_hints        - LSP inlay hints, buffer
--      -> toggle_semantic_tokens    - LSP semantic tokens, buffer
--      -> toggle_git_signs          - gitsigns sign column
--      -> toggle_dim                - dim inactive scopes
--      -> toggle_animations         - snacks animations
--      -> toggle_indent_guides      - indent guides
--      -> toggle_smooth_scroll      - smooth scrolling
--      -> toggle_zen                - zen mode
--      -> toggle_zoom               - zoom the window
--      -> toggle_profiler           - lua profiler
--      -> toggle_profiler_highlights - profiler highlights

local M = {}
local util = require("config.util")

--- @param bool boolean|nil
--- @return string
local function bool2str(bool) return bool and "ON" or "OFF" end

--- Report a toggle state.
--- @param scope string "Global", "Buffer" or "Window"
--- @param name string
--- @param state boolean|nil
local function report(scope, name, state)
  util.notify(("%s [%s]: `%s`"):format(scope, name, bool2str(state)))
end

--- Toggle format on save globally; clears the buffer override.
function M.toggle_autoformat()
  local state = not (vim.g.autoformat == nil or vim.g.autoformat)
  vim.g.autoformat = state
  vim.b.autoformat = nil
  report("Global", "Autoformat", state)
end

--- Toggle format on save for the current buffer.
function M.toggle_buffer_autoformat()
  local state = not util.autoformat_enabled(0)
  vim.b.autoformat = state
  report("Buffer", "Autoformat", state)
end

--- Toggle spell checking.
function M.toggle_spell()
  vim.wo.spell = not vim.wo.spell
  report("Window", "Spell check", vim.wo.spell)
end

--- Toggle line wrap.
function M.toggle_wrap()
  vim.wo.wrap = not vim.wo.wrap
  report("Window", "Line wrap", vim.wo.wrap)
end

--- Toggle relative line numbers.
function M.toggle_relativenumber()
  vim.wo.relativenumber = not vim.wo.relativenumber
  report("Window", "Relative number", vim.wo.relativenumber)
end

local saved_numbers = { number = true, relativenumber = true }

--- Toggle all line numbers, restoring the previous number style.
function M.toggle_line_numbers()
  local on = vim.wo.number or vim.wo.relativenumber
  if on then
    saved_numbers =
      { number = vim.wo.number, relativenumber = vim.wo.relativenumber }
    vim.wo.number, vim.wo.relativenumber = false, false
  else
    vim.wo.number = saved_numbers.number
    vim.wo.relativenumber = saved_numbers.relativenumber
  end
  report("Window", "Line numbers", not on)
end

--- Toggle diagnostics.
function M.toggle_diagnostics()
  local state = not vim.diagnostic.is_enabled()
  vim.diagnostic.enable(state)
  report("Global", "Diagnostics", state)
end

local conceal_on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2

--- Toggle conceallevel between 0 and its configured value.
function M.toggle_conceal()
  local state = vim.wo.conceallevel == 0
  vim.wo.conceallevel = state and conceal_on or 0
  report("Window", "Conceal", state)
end

local tabline_on = vim.o.showtabline > 0 and vim.o.showtabline or 2

--- Toggle the tabline between hidden and its configured value.
function M.toggle_tabline()
  local state = vim.o.showtabline == 0
  vim.o.showtabline = state and tabline_on or 0
  report("Global", "Tabline", state)
end

--- Toggle treesitter highlighting for the current buffer.
function M.toggle_buffer_syntax()
  local state = not vim.b.ts_highlight
  vim.treesitter[state and "start" or "stop"]()
  report("Buffer", "Treesitter highlight", state)
end

--- Toggle background between dark and light.
function M.toggle_background()
  vim.o.background = vim.o.background == "dark" and "light" or "dark"
  report("Global", "Dark background", vim.o.background == "dark")
end

--- Toggle LSP inlay hints for the current buffer.
function M.toggle_inlay_hints()
  local state = not vim.lsp.inlay_hint.is_enabled({ bufnr = 0 })
  vim.lsp.inlay_hint.enable(state, { bufnr = 0 })
  report("Buffer", "Inlay hints", state)
end

--- Toggle LSP semantic tokens for the current buffer, for when one heavy
--- file drags the whole session.
function M.toggle_semantic_tokens()
  local bufnr = vim.api.nvim_get_current_buf()
  local state = vim.b[bufnr].semantic_tokens_enabled == false
  vim.b[bufnr].semantic_tokens_enabled = state
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr })) do
    if client:supports_method("textDocument/semanticTokens/full") then
      vim.lsp.semantic_tokens[state and "start" or "stop"](bufnr, client.id)
    end
  end
  report("Buffer", "LSP semantic tokens", state)
end

--- Toggle the gitsigns sign column.
function M.toggle_git_signs()
  if not util.is_available("gitsigns.nvim") then
    util.notify("Plugin 'gitsigns.nvim' not available")
    return
  end
  local state = not require("gitsigns.config").config.signcolumn
  require("gitsigns").toggle_signs(state)
  report("Global", "Git signs", state)
end

--- Toggle dimming of inactive scopes.
function M.toggle_dim()
  local state = not Snacks.dim.enabled
  Snacks.dim[state and "enable" or "disable"]()
  report("Global", "Dimming", state)
end

--- Toggle snacks animations.
function M.toggle_animations()
  local state = vim.g.snacks_animate == false
  vim.g.snacks_animate = state
  report("Global", "Animations", state)
end

--- Toggle indent guides.
function M.toggle_indent_guides()
  local state = not Snacks.indent.enabled
  Snacks.indent[state and "enable" or "disable"]()
  report("Global", "Indent guides", state)
end

--- Toggle smooth scrolling.
function M.toggle_smooth_scroll()
  local state = not Snacks.scroll.enabled
  Snacks.scroll[state and "enable" or "disable"]()
  report("Global", "Smooth scroll", state)
end

--- Whether the zen/zoom window is open.
--- @return boolean
local function zen_open()
  return Snacks.zen.win and Snacks.zen.win:valid() or false
end

--- Toggle zen mode.
function M.toggle_zen()
  local state = not zen_open()
  if state then
    Snacks.zen()
  else
    Snacks.zen.win:close()
  end
  report("Window", "Zen mode", state)
end

--- Toggle zoom of the current window.
function M.toggle_zoom()
  local state = not zen_open()
  if state then
    Snacks.zen.zoom()
  else
    Snacks.zen.win:close()
  end
  report("Window", "Zoom", state)
end

--- Toggle the lua profiler.
function M.toggle_profiler()
  local state = not Snacks.profiler.running()
  Snacks.profiler[state and "start" or "stop"]()
  report("Global", "Profiler", state)
end

--- Toggle profiler highlights.
function M.toggle_profiler_highlights()
  local state = not Snacks.profiler.ui.enabled
  Snacks.profiler.ui[state and "show" or "hide"]()
  report("Global", "Profiler highlights", state)
end

return M
