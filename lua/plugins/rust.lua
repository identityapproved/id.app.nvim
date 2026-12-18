-- Rust
-- rust-analyzer through rustaceanvim, crate versions in Cargo.toml, and
-- codelldb debugging. Adapted from LazyVim 16.0.3 extras/lang/rust.lua
-- (Apache-2.0, https://github.com/LazyVim/LazyVim). Mason tools and
-- parsers live in lsp.lua and treesitter.lua.
-- NOTE: the toolchain is the system rust-bin; std-library completion needs
-- rust-src, which this sysroot lacks.

--    Sections:
--      -> crates.nvim         [Cargo.toml versions]
--      -> rustaceanvim        [rust-analyzer + debugging]

return {
  -- crates.nvim [Cargo.toml versions]
  -- https://github.com/Saecki/crates.nvim
  {
    "Saecki/crates.nvim",
    event = { "BufRead Cargo.toml" },
    opts = {
      completion = { crates = { enabled = true } },
      lsp = { enabled = true, actions = true, completion = true, hover = true },
    },
  },

  -- rustaceanvim [rust-analyzer + debugging]
  -- https://github.com/mrcjkb/rustaceanvim
  -- NOTE: pinned to the v9 major: it gates hard on the Neovim version, and a
  -- major range keeps the next such bump from arriving unannounced.
  {
    "mrcjkb/rustaceanvim",
    version = "^9",
    ft = { "rust" },
    opts = function()
      local server = {
        on_attach = function(_, bufnr)
          require("config.keymaps").apply_ft_mappings("rust", bufnr)
        end,
        default_settings = {
          ["rust-analyzer"] = {
            cargo = {
              allFeatures = true,
              loadOutDirsFromCheck = true,
              buildScripts = { enable = true },
            },
            checkOnSave = true,
            -- clippy diagnostics instead of plain `cargo check`
            check = { command = "clippy", extraArgs = { "--no-deps" } },
            diagnostics = { enable = true },
            procMacro = { enable = true },
            files = {
              exclude = {
                ".direnv",
                ".git",
                ".jj",
                ".github",
                ".gitlab",
                "bin",
                "node_modules",
                "target",
                "venv",
                ".venv",
              },
              watcher = "client",
            },
          },
        },
      }
      -- NOTE: rustaceanvim starts rust-analyzer itself, so blink's
      -- completion capabilities are passed by hand.
      local ok, blink = pcall(require, "blink.cmp")
      if ok and blink.get_lsp_capabilities then
        server.capabilities = blink.get_lsp_capabilities(server.capabilities)
      end
      return { server = server }
    end,
    config = function(_, opts)
      local codelldb = vim.fn.exepath("codelldb")
      if codelldb ~= "" and vim.env.MASON then
        local library_path = vim.fn.expand("$MASON/opt/lldb/lib/liblldb.so")
        opts.dap = {
          adapter = require("rustaceanvim.config").get_codelldb_adapter(
            codelldb,
            library_path
          ),
        }
      end
      vim.g.rustaceanvim =
        vim.tbl_deep_extend("keep", vim.g.rustaceanvim or {}, opts or {})
      if vim.fn.executable("rust-analyzer") == 0 then
        vim.notify(
          "rust-analyzer not found in PATH",
          vim.log.levels.ERROR,
          { title = "rustaceanvim" }
        )
      end
    end,
  },
}
