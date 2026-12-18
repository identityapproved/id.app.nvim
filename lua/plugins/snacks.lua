-- Snacks
-- snacks.nvim modules: bigfile, explorer, indent, input, picker, notifier,
-- quickfile, scope, scroll, statuscolumn, words, terminal; scratch,
-- profiler, zen and dim are used on demand from keymaps. Adapted
-- from LazyVim 16.0.3 (plugins/init.lua, ui.lua,
-- extras/editor/snacks_picker.lua, snacks_explorer.lua; Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> terminal window navigation
--      -> snacks.nvim         [utility collection]

local util = require("config.util")

-- terminal window navigation --------------------------------------------
--- Move to window `dir` unless the terminal is floating.
--- @param dir string wincmd direction
local function term_nav(dir)
  return function(self)
    return self:is_floating() and "<c-" .. dir .. ">"
      or vim.schedule(function() vim.cmd.wincmd(dir) end)
  end
end

return {
  -- snacks.nvim [utility collection]
  -- https://github.com/folke/snacks.nvim
  {
    "folke/snacks.nvim",
    -- NOTE: eager: bigfile, quickfile and statuscolumn act on the first
    -- buffer, and keymaps use the Snacks global.
    priority = 1000,
    lazy = false,
    ---@type snacks.Config
    opts = {
      dashboard = { enabled = false, preset = { keys = {} } },
      bigfile = { enabled = true },
      explorer = {
        enabled = true,
        hidden = true,
        ignored = true,
        follow = true,
      },
      indent = { enabled = true },
      input = { enabled = true },
      picker = {
        enabled = true,
        sources = {
          explorer = {
            -- use sidebar preset but place it on the right
            layout = { preset = "right" },
            hidden = true,
            ignored = true,
            follow = true,
          },
        },
        win = {
          input = {
            keys = {
              ["<a-c>"] = { "toggle_cwd", mode = { "n", "i" } },
              ["<a-s>"] = { "flash", mode = { "n", "i" } },
              ["s"] = { "flash" },
            },
          },
        },
        actions = {
          -- flip between the project root and the cwd
          toggle_cwd = function(p)
            local root = util.root(p.input.filter.current_buf)
            local cwd = vim.fs.normalize(vim.uv.cwd() or ".")
            p:set_cwd(p:cwd() == root and cwd or root)
            p:find()
          end,
          flash = function(picker)
            require("flash").jump({
              pattern = "^",
              label = { after = { 0, 0 } },
              search = {
                mode = "search",
                exclude = {
                  function(win)
                    return vim.bo[vim.api.nvim_win_get_buf(win)].filetype
                      ~= "snacks_picker_list"
                  end,
                },
              },
              action = function(match)
                local idx = picker.list:row2idx(match.pos[1])
                picker.list:_move(idx, true, true)
              end,
            })
          end,
        },
      },
      notifier = { enabled = true },
      quickfile = { enabled = true },
      scope = { enabled = true },
      -- Smooth scrolling interpolates a redraw per frame, which is the most
      -- expensive UI feature enabled here. NormalNvim disables its animation plugin
      -- outright on weak devices for the same reason. Toggle back with <leader>uS.
      scroll = { enabled = false },
      statuscolumn = { enabled = true },
      words = { enabled = true },
      terminal = {
        win = {
          keys = {
            nav_h = {
              "<C-h>",
              term_nav("h"),
              desc = "Go to Left Window",
              expr = true,
              mode = "t",
            },
            nav_j = {
              "<C-j>",
              term_nav("j"),
              desc = "Go to Lower Window",
              expr = true,
              mode = "t",
            },
            nav_k = {
              "<C-k>",
              term_nav("k"),
              desc = "Go to Upper Window",
              expr = true,
              mode = "t",
            },
            nav_l = {
              "<C-l>",
              term_nav("l"),
              desc = "Go to Right Window",
              expr = true,
              mode = "t",
            },
            hide_slash = {
              "<C-/>",
              "hide",
              desc = "Hide Terminal",
              mode = "t",
            },
            hide_underscore = {
              "<c-_>",
              "hide",
              desc = "which_key_ignore",
              mode = "t",
            },
          },
        },
      },
    },
    config = function(_, opts)
      -- noice owns vim.notify; snacks.notifier must not take it over
      local notify = vim.notify
      require("snacks").setup(opts)
      vim.notify = notify
    end,
  },
}
