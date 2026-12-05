-- glow in a terminal tab: a normal window, so tmux-navigator and :q just work.
-- Width comes from the pty itself: it starts narrower than the window, so &columns overflows.
-- Not <leader>m (marks.nvim) or <leader>c (LazyVim code group).
vim.keymap.set(
  "n",
  "<leader>p",
  "<cmd>tab terminal glow -s ~/.config/glow/themes/lain.json -w $(tput cols) %:p:S<cr>",
  { buffer = true, desc = "Markdown Preview (glow)" }
)

-- glow in a tmux popup as wide as the note's longest line, capped at 85% of the client; q closes.
vim.keymap.set("n", "<leader>P", function()
  if not vim.env.TMUX then
    vim.notify("glow popup needs tmux", vim.log.levels.WARN)
    return
  end
  local need = 0
  for _, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
    need = math.max(need, vim.fn.strdisplaywidth(line))
  end
  local client = tonumber(vim.fn.system({ "tmux", "display-message", "-p", "#{client_width}" })) or 80
  -- +6: popup border plus glow's margins; capped at 85%, like the other tmux popups
  local width = math.min(need + 6, math.floor(client * 0.85))
  -- Popups get tmux's global env, which has PAGER=less but not LESS=-R, so colours would print raw.
  local cmd = "LESS=-R glow -s ~/.config/glow/themes/lain.json -w $(tput cols) -p "
    .. vim.fn.shellescape(vim.fn.expand("%:p"))
  vim.system({ "tmux", "display-popup", "-E", "-w", tostring(width), "-h", "98%", cmd })
end, { buffer = true, desc = "Markdown Preview (glow popup)" })
