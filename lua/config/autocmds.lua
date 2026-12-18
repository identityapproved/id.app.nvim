-- Autocmds
-- Load events and buffer behaviours that do not belong to a plugin.
-- Base autocmds adapted from LazyVim 16.0.3 lua/lazyvim/config/autocmds.lua
-- (Apache-2.0, https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> User File/GitFile/Deferred events
--      -> files and windows
--      -> filetypes
--      -> markdown
--      -> buffer keymaps

local util = require("config.util")
local autocmd = vim.api.nvim_create_autocmd

--- Create or clear a config augroup.
--- @param name string
--- @return integer
local function augroup(name)
  return vim.api.nvim_create_augroup("config_" .. name, { clear = true })
end

-- User File/GitFile/Deferred events ---------------------------------------
local file_fired = false
autocmd({ "BufReadPost", "BufNewFile", "BufWritePost" }, {
  group = augroup("file_events"),
  desc = "Fire User File and User GitFile on the first real file",
  callback = function(args)
    local buf = args.buf
    if vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == "" then
      return
    end
    if not file_fired then
      file_fired = true
      util.trigger_event("User File", buf)
    end
    if vim.fs.root(buf, ".git") then
      util.trigger_event("User GitFile", buf)
      return true
    end
  end,
})

local deferred_fired = false
autocmd("VimEnter", {
  group = augroup("deferred_event"),
  once = true,
  desc = "Fire User Deferred once startup is done",
  callback = function()
    vim.defer_fn(function()
      if deferred_fired then return end
      deferred_fired = true
      util.trigger_event("User Deferred")
    end, 0)
  end,
})

-- files and windows -------------------------------------------------------
autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
  group = augroup("checktime"),
  desc = "Reload files changed outside nvim",
  callback = function()
    if vim.o.buftype ~= "nofile" then vim.cmd("checktime") end
  end,
})

autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  desc = "Highlight yanked text",
  callback = function() vim.hl.hl_op() end,
})

autocmd("VimResized", {
  group = augroup("resize_splits"),
  desc = "Equalize splits in every tab on resize",
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

autocmd("BufReadPost", {
  group = augroup("last_loc"),
  desc = "Restore the last cursor position",
  callback = function(event)
    local buf = event.buf
    if vim.bo[buf].filetype == "gitcommit" or vim.b[buf].config_last_loc then
      return
    end
    vim.b[buf].config_last_loc = true
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

autocmd("BufWritePre", {
  group = augroup("auto_create_dir"),
  desc = "Create missing parent directories on save",
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then return end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})

-- filetypes ---------------------------------------------------------------
autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = {
    "checkhealth",
    "dap-float",
    "gitsigns-blame",
    "grug-far",
    "help",
    "lspinfo",
    "notify",
    "qf",
    "startuptime",
  },
  desc = "Close helper buffers with q",
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.schedule(function()
      vim.keymap.set("n", "q", function()
        vim.cmd("close")
        pcall(vim.api.nvim_buf_delete, event.buf, { force = true })
      end, { buffer = event.buf, silent = true, desc = "Quit buffer" })
    end)
  end,
})

autocmd("FileType", {
  group = augroup("man_unlisted"),
  pattern = { "man" },
  desc = "Keep man pages out of the buffer list",
  callback = function(event) vim.bo[event.buf].buflisted = false end,
})

autocmd("FileType", {
  group = augroup("wrap_spell"),
  pattern = { "text", "plaintex", "typst", "gitcommit", "markdown" },
  desc = "Wrap and spell-check prose",
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})

autocmd("FileType", {
  group = augroup("json_conceal"),
  pattern = { "json", "jsonc", "json5" },
  desc = "Show JSON quotes",
  callback = function() vim.opt_local.conceallevel = 0 end,
})

-- markdown ----------------------------------------------------------------
autocmd("BufWritePre", {
  group = augroup("markdown_typography"),
  pattern = { "*.md", "*.markdown" },
  desc = "Normalize markdown typography on save",
  callback = function(args)
    -- NOTE: ~30 gsub passes plus an inline-code scanner per line stall :w
    -- visibly on a long note on this hardware.
    if require("config.bigfile").is_big_file(args.buf) then return end
    local ft = vim.bo[args.buf].filetype
    if ft == "markdown" or ft == "markdown_inline" then
      require("config.markdown").normalize_typography(args.buf)
    end
  end,
})

-- buffer keymaps ----------------------------------------------------------
autocmd("LspAttach", {
  group = augroup("lsp_mappings"),
  desc = "Apply LSP keymaps to the attached buffer",
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if client then
      require("config.keymaps").apply_lsp_mappings(client, args.buf)
    end
  end,
})

autocmd("FileType", {
  group = augroup("ft_mappings"),
  pattern = { "markdown", "markdown_inline", "python", "lua" },
  desc = "Apply filetype keymaps to the buffer",
  callback = function(args)
    require("config.keymaps").apply_ft_mappings(args.match, args.buf)
  end,
})
