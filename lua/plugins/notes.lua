-- Notes
-- zk notebook: LSP for note links and note commands.

--    Sections:
--      -> zk-nvim             [zk notebook]

return {
  -- zk-nvim [zk notebook]
  -- https://github.com/zk-org/zk-nvim
  {
    "zk-org/zk-nvim",
    ft = "markdown",
    cmd = { "ZkNewPrompt", "ZkNew", "ZkNotes", "ZkTags", "ZkIndex" },
    dependencies = {
      "ibhagwan/fzf-lua",
    },
    config = function()
      require("zk").setup({
        picker = "fzf_lua",
        lsp = {
          config = {
            name = "zk",
            cmd = { "zk", "lsp" },
            filetypes = { "markdown" },
          },
          auto_attach = {
            enabled = true,
          },
        },
      })

      vim.api.nvim_create_user_command("ZkNewPrompt", function()
        local title = vim.fn.input("Title: ")
        if title == "" then title = os.date("%Y-%m-%d") end
        require("zk").new({ title = title })
      end, { desc = "Zk new note (prompt/date)" })
    end,
  },
}
