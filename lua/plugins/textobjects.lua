-- Textobjects
-- Extended a/i textobjects and treesitter-aware comment strings. Adapted
-- from LazyVim 16.0.3 lua/lazyvim/plugins/coding.lua (Apache-2.0,
-- https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> mini.ai             [a/i textobjects]
--      -> ts-comments.nvim    [commentstring per node]

--- Whole-buffer textobject: `ag` all lines, `ig` without blank edges.
--- @param ai_type string "a" or "i"
--- @return table region
local function ai_buffer(ai_type)
  local start_line, end_line = 1, vim.fn.line("$")
  if ai_type == "i" then
    local first = vim.fn.nextnonblank(start_line)
    local last = vim.fn.prevnonblank(end_line)
    if first == 0 or last == 0 then
      return { from = { line = start_line, col = 1 } }
    end
    start_line, end_line = first, last
  end
  local to_col = math.max(vim.fn.getline(end_line):len(), 1)
  return {
    from = { line = start_line, col = 1 },
    to = { line = end_line, col = to_col },
  }
end

local ai_objects = {
  { " ", desc = "whitespace" },
  { '"', desc = '" string' },
  { "'", desc = "' string" },
  { "(", desc = "() block" },
  { ")", desc = "() block with ws" },
  { "<", desc = "<> block" },
  { ">", desc = "<> block with ws" },
  { "?", desc = "user prompt" },
  { "U", desc = "use/call without dot" },
  { "[", desc = "[] block" },
  { "]", desc = "[] block with ws" },
  { "_", desc = "underscore" },
  { "`", desc = "` string" },
  { "a", desc = "argument" },
  { "b", desc = ")]} block" },
  { "c", desc = "class" },
  { "d", desc = "digit(s)" },
  { "e", desc = "CamelCase / snake_case" },
  { "f", desc = "function" },
  { "g", desc = "entire file" },
  { "i", desc = "indent" },
  { "o", desc = "block, conditional, loop" },
  { "q", desc = "quote `\"'" },
  { "t", desc = "tag" },
  { "u", desc = "use/call" },
  { "{", desc = "{} block" },
  { "}", desc = "{} with ws" },
}

--- Register the textobject names with which-key.
local function ai_whichkey()
  if not require("config.util").is_available("which-key.nvim") then return end
  local ret = { mode = { "o", "x" } }
  local prefixes = {
    around = "a",
    inside = "i",
    around_next = "an",
    inside_next = "in",
    around_last = "al",
    inside_last = "il",
  }
  for name, prefix in pairs(prefixes) do
    ret[#ret + 1] = {
      prefix,
      group = name:gsub("^around_", ""):gsub("^inside_", ""),
    }
    for _, obj in ipairs(ai_objects) do
      ret[#ret + 1] = { prefix .. obj[1], desc = obj.desc }
    end
  end
  require("which-key").add(ret, { notify = false })
end

return {
  -- mini.ai [a/i textobjects]
  -- https://github.com/nvim-mini/mini.ai
  {
    "nvim-mini/mini.ai",
    event = "User Deferred",
    opts = function()
      local ai = require("mini.ai")
      return {
        n_lines = 500,
        custom_textobjects = {
          o = ai.gen_spec.treesitter({
            a = { "@block.outer", "@conditional.outer", "@loop.outer" },
            i = { "@block.inner", "@conditional.inner", "@loop.inner" },
          }),
          f = ai.gen_spec.treesitter({
            a = "@function.outer",
            i = "@function.inner",
          }),
          c = ai.gen_spec.treesitter({
            a = "@class.outer",
            i = "@class.inner",
          }),
          t = {
            "<([%p%w]-)%f[^<%w][^<>]->.-</%1>",
            "^<.->().*()</[^/]->$",
          },
          d = { "%f[%d]%d+" },
          e = {
            {
              "%u[%l%d]+%f[^%l%d]",
              "%f[%S][%l%d]+%f[^%l%d]",
              "%f[%P][%l%d]+%f[^%l%d]",
              "^[%l%d]+%f[^%l%d]",
            },
            "^().*()$",
          },
          g = ai_buffer,
          u = ai.gen_spec.function_call(),
          U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }),
        },
      }
    end,
    config = function(_, opts)
      require("mini.ai").setup(opts)
      vim.schedule(ai_whichkey)
    end,
  },

  -- ts-comments.nvim [commentstring per node]
  -- https://github.com/folke/ts-comments.nvim
  {
    "folke/ts-comments.nvim",
    event = "User Deferred",
    opts = {},
  },
}
