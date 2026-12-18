-- Bars
-- Statusline and bufferline. Adapted from LazyVim 16.0.3
-- lua/lazyvim/plugins/ui.lua and util/lualine.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> lualine helpers
--      -> lualine.nvim        [statusline]
--      -> bufferline.nvim     [bufferline]

local util = require("config.util")

-- Text in a highlight group's fg (and bold/italic), lualine-escaped.
local function format(component, text, hl_group)
  text = text:gsub("%%", "%%%%")
  if not hl_group or hl_group == "" then return text end
  component.hl_cache = component.hl_cache or {}
  local lualine_hl = component.hl_cache[hl_group]
  if not lualine_hl then
    local utils = require("lualine.utils.utils")
    local gui = vim.tbl_filter(function(x) return x end, {
      utils.extract_highlight_colors(hl_group, "bold") and "bold",
      utils.extract_highlight_colors(hl_group, "italic") and "italic",
    })
    lualine_hl = component:create_hl({
      fg = utils.extract_highlight_colors(hl_group, "fg"),
      gui = #gui > 0 and table.concat(gui, ",") or nil,
    }, "LV_" .. hl_group)
    component.hl_cache[hl_group] = lualine_hl
  end
  return component:format_hl(lualine_hl) .. text .. component:get_default_hl()
end

-- File path relative to the cwd (else the root), shortened to 3 parts.
local function pretty_path(self)
  local path = vim.fn.expand("%:p")
  if path == "" then return "" end
  path = vim.fs.normalize(path)
  local root, cwd = util.root(), util.cwd()
  if path:find(cwd, 1, true) == 1 then
    path = path:sub(#cwd + 2)
  elseif path:find(root, 1, true) == 1 then
    path = path:sub(#root + 2)
  end
  local parts = vim.split(path, "/")
  if #parts > 3 then
    parts = { parts[1], "…", unpack(parts, #parts - 1, #parts) }
  end
  parts[#parts] =
    format(self, parts[#parts], vim.bo.modified and "MatchParen" or "Bold")
  local dir = ""
  if #parts > 1 then
    dir = table.concat({ unpack(parts, 1, #parts - 1) }, "/") .. "/"
  end
  local readonly = vim.bo.readonly
      and format(self, " \u{f033e} ", "MatchParen")
    or ""
  return dir .. parts[#parts] .. readonly
end

-- Root dir name, shown only when it differs from the cwd.
local function root_name()
  local root, cwd = util.root(), util.cwd()
  if root == cwd then return nil end
  return vim.fs.basename(root)
end

return {
  -- lualine.nvim [statusline]
  -- https://github.com/nvim-lualine/lualine.nvim
  {
    "nvim-lualine/lualine.nvim",
    event = "User Deferred",
    init = function()
      vim.g.lualine_laststatus = vim.o.laststatus
      if vim.fn.argc(-1) > 0 then
        -- blank statusline until lualine loads
        vim.o.statusline = " "
      else
        -- no statusline on the dashboard
        vim.o.laststatus = 0
      end
    end,
    opts = function()
      local icons = require("config.icons").icons
      vim.o.laststatus = vim.g.lualine_laststatus
      return {
        options = {
          theme = "auto",
          globalstatus = vim.o.laststatus == 3,
          disabled_filetypes = {
            statusline = {
              "dashboard",
              "alpha",
              "ministarter",
              "snacks_dashboard",
            },
          },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch" },
          lualine_c = {
            {
              function() return "\u{f126d}  " .. root_name() end,
              cond = function() return root_name() ~= nil end,
              color = function() return { fg = Snacks.util.color("Special") } end,
            },
            {
              "diagnostics",
              symbols = {
                error = icons.diagnostics.Error,
                warn = icons.diagnostics.Warn,
                info = icons.diagnostics.Info,
                hint = icons.diagnostics.Hint,
              },
            },
            {
              "filetype",
              icon_only = true,
              separator = "",
              padding = { left = 1, right = 0 },
            },
            { pretty_path },
          },
          lualine_x = {
            Snacks.profiler.status(),
            -- stylua: ignore start
            {
              function() return require("noice").api.status.command.get() end,
              cond = function() return package.loaded["noice"] and require("noice").api.status.command.has() end,
              color = function() return { fg = Snacks.util.color("Statement") } end,
            },
            {
              function() return require("noice").api.status.mode.get() end,
              cond = function() return package.loaded["noice"] and require("noice").api.status.mode.has() end,
              color = function() return { fg = Snacks.util.color("Constant") } end,
            },
            {
              function() return "\u{f46f}  " .. require("dap").status() end,
              cond = function() return package.loaded["dap"] and require("dap").status() ~= "" end,
              color = function() return { fg = Snacks.util.color("Debug") } end,
            },
            {
              require("lazy.status").updates,
              cond = require("lazy.status").has_updates,
              color = function() return { fg = Snacks.util.color("Special") } end,
            },
            -- stylua: ignore end
            {
              "diff",
              symbols = {
                added = icons.git.added,
                modified = icons.git.modified,
                removed = icons.git.removed,
              },
              source = function()
                local gitsigns = vim.b.gitsigns_status_dict
                if gitsigns then
                  return {
                    added = gitsigns.added,
                    modified = gitsigns.changed,
                    removed = gitsigns.removed,
                  }
                end
              end,
            },
          },
          lualine_y = {
            { "progress", separator = " ", padding = { left = 1, right = 0 } },
            { "location", padding = { left = 0, right = 1 } },
          },
          lualine_z = {
            function() return "\u{f43a} " .. os.date("%R") end,
          },
        },
        extensions = { "lazy", "fzf" },
      }
    end,
  },

  -- bufferline.nvim [bufferline]
  -- https://github.com/akinsho/bufferline.nvim
  {
    "akinsho/bufferline.nvim",
    event = "User Deferred",
    opts = {
      options = {
        -- stylua: ignore
        close_command = function(n) Snacks.bufdelete(n) end,
        -- stylua: ignore
        right_mouse_command = function(n) Snacks.bufdelete(n) end,
        diagnostics = "nvim_lsp",
        always_show_bufferline = false,
        diagnostics_indicator = function(_, _, diag)
          local icons = require("config.icons").icons.diagnostics
          local ret = (diag.error and icons.Error .. diag.error .. " " or "")
            .. (diag.warning and icons.Warn .. diag.warning or "")
          return vim.trim(ret)
        end,
        offsets = {
          { filetype = "snacks_layout_box" },
        },
      },
    },
    config = function(_, opts)
      require("bufferline").setup(opts)
      -- restore the bufferline after a session load
      vim.api.nvim_create_autocmd({ "BufAdd", "BufDelete" }, {
        callback = function()
          -- selene: allow(undefined_variable)
          vim.schedule(function() pcall(nvim_bufferline) end)
        end,
      })
    end,
  },
}
