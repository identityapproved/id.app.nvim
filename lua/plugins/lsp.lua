-- LSP
-- Language servers, their installer, and idle-server collection. Every
-- server and Mason tool of the config is declared here. Adapted from
-- LazyVim 16.0.3 lua/lazyvim/plugins/lsp/init.lua and extras/lang/go.lua
-- (Apache-2.0, https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> servers                  [server table, per language]
--      -> nvim-lspconfig           [lsp configs + enable]
--      -> mason.nvim               [tool installer]
--      -> garbage-day.nvim         [stop idle servers]

local icons = require("config.icons").icons
local has_go = vim.fn.executable("go") == 1

-- servers -----------------------------------------------------------------

--- Append the OpenCode server caches to PATH, so npm-only servers it
--- fetched are found. Appended so they never shadow Mason or system
--- binaries; resolved once per start.
local function add_opencode_paths()
  local dirs = { vim.fn.expand("$HOME/.cache/opencode/bin") }
  vim.list_extend(
    dirs,
    vim.fn.glob(
      vim.fn.expand("$HOME/.cache/opencode/packages/*/node_modules/.bin"),
      true,
      true
    )
  )
  for _, dir in ipairs(dirs) do
    if not (":" .. vim.env.PATH .. ":"):find(":" .. dir .. ":", 1, true) then
      vim.env.PATH = vim.env.PATH .. ":" .. dir
    end
  end
end

--- Server table: name -> config passed to vim.lsp.config(). Extra
--- fields: enabled = false never starts it; mason = false keeps it away
--- from mason-lspconfig.
--- @return table<string, table|boolean>
local function servers()
  add_opencode_paths()
  local s = {
    ["*"] = {
      capabilities = {
        workspace = {
          fileOperations = { didRename = true, willRename = true },
        },
      },
    },
    stylua = { enabled = false },

    -- lua
    lua_ls = {
      settings = {
        Lua = {
          workspace = { checkThirdParty = false },
          codeLens = { enable = true },
          completion = { callSnippet = "Replace" },
          doc = { privateName = { "^_" } },
          hint = {
            enable = true,
            setType = false,
            paramType = true,
            paramName = "Disable",
            semicolon = "Disable",
            arrayIndex = "Disable",
          },
        },
      },
    },

    -- python: basedpyright is started by its own FileType autocmd below;
    -- ruff handles lint, import sorting and quick fixes.
    basedpyright = { enabled = false },
    pyright = { enabled = false },
    ruff_lsp = { enabled = false },
    ruff = {
      cmd_env = { RUFF_TRACE = "messages" },
      init_options = {
        settings = { organizeImports = true, logLevel = "error" },
      },
    },

    -- rust: rustaceanvim starts rust-analyzer itself
    rust_analyzer = { enabled = false },
    bacon_ls = { enabled = false },

    -- shared with the agent harnesses; Mason installs these
    zls = {},
    taplo = {},
    wgsl_analyzer = {},
  }

  -- c: Mason's clangd by absolute path, because the system LLVM precedes
  -- Mason on PATH; plain clangd until Mason has installed it.
  local clangd = vim.fn.expand("$HOME/.local/share/nvim/mason/bin/clangd")
  if vim.fn.executable(clangd) == 0 then clangd = "clangd" end
  if vim.fn.executable(clangd) == 1 then
    s.clangd = {
      cmd = {
        clangd,
        "--background-index",
        "--clang-tidy",
        "--header-insertion=iwyu",
        "--completion-style=detailed",
        "--function-arg-placeholders",
        "--fallback-style=llvm",
      },
      on_attach = function(client, bufnr)
        if client.server_capabilities.inlayHintProvider then
          vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
        end
      end,
    }
  end

  -- npm-only, supplied by OpenCode's cache when present
  if vim.fn.executable("bash-language-server") == 1 then s.bashls = {} end
  if vim.fn.executable("typescript-language-server") == 1 then s.ts_ls = {} end

  -- go: only with a Go toolchain, Mason builds gopls with `go install`
  if has_go then
    s.gopls = {
      init_options = { semanticTokens = true },
      settings = {
        gopls = {
          gofumpt = true,
          codelenses = {
            gc_details = false,
            generate = true,
            regenerate_cgo = true,
            run_govulncheck = true,
            test = true,
            tidy = true,
            upgrade_dependency = true,
            vendor = true,
          },
          hints = {
            assignVariableTypes = true,
            compositeLiteralFields = true,
            compositeLiteralTypes = true,
            constantValues = true,
            functionTypeParameters = true,
            parameterNames = true,
            rangeVariableTypes = true,
          },
          analyses = {
            nilness = true,
            unusedparams = true,
            unusedwrite = true,
            useany = true,
          },
          usePlaceholders = true,
          completeUnimported = true,
          staticcheck = true,
          directoryFilters = {
            "-.git",
            "-.vscode",
            "-.idea",
            "-.vscode-test",
            "-node_modules",
          },
        },
      },
    }
  end
  return s
end

--- Per-server setup hooks; returning true skips the default setup.
local setup = {
  ruff = function()
    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup(
        "config_ruff_hover",
        { clear = true }
      ),
      desc = "Leave hover to basedpyright",
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.name == "ruff" then
          client.server_capabilities.hoverProvider = false
        end
      end,
    })
  end,
  gopls = function()
    -- NOTE: gopls only advertises semantic tokens when asked; fill in the
    -- legend.
    Snacks.util.lsp.on({ name = "gopls" }, function(_, client)
      local init = client.config and client.config.init_options
      if
        init
        and init.semanticTokens
        and not client.server_capabilities.semanticTokensProvider
      then
        local semantic = client.config.capabilities.textDocument.semanticTokens
        client.server_capabilities.semanticTokensProvider = {
          full = true,
          legend = {
            tokenTypes = semantic.tokenTypes,
            tokenModifiers = semantic.tokenModifiers,
          },
          range = true,
        }
      end
    end)
  end,
}

--- Start basedpyright for a python buffer.
--- @param buf integer
local function start_basedpyright(buf)
  local python = require("config.python")
  local root = python.root(buf)
  local caps = vim.lsp.protocol.make_client_capabilities()
  local ok, blink = pcall(require, "blink.cmp")
  if ok and blink.get_lsp_capabilities then
    caps = blink.get_lsp_capabilities(caps)
  end
  vim.lsp.start({
    name = "basedpyright",
    -- NOTE: absolute Mason path, the cmd that attached a working client in
    -- testing, independent of $PATH timing.
    cmd = {
      vim.fn.expand(
        "$HOME/.local/share/nvim/mason/bin/basedpyright-langserver"
      ),
      "--stdio",
    },
    root_dir = root,
    capabilities = caps,
    before_init = function(_, config)
      config.settings = vim.tbl_deep_extend("force", config.settings or {}, {
        python = { pythonPath = python.venv_python(root) },
      })
    end,
    settings = {
      basedpyright = {
        analysis = {
          autoSearchPaths = true,
          useLibraryCodeForTypes = true,
          diagnosticMode = "openFilesOnly",
          typeCheckingMode = "basic",
        },
      },
    },
  }, { bufnr = buf })
end

-- Mason packages: language servers, formatters, linters, debug adapters.
local mason_tools = {
  "stylua",
  "shfmt",
  -- python
  "black",
  "debugpy",
  "isort",
  "basedpyright",
  "ruff",
  -- rust: rust-analyzer is a standalone binary, Mason's bin is on PATH
  "codelldb",
  "rust-analyzer",
  -- c
  "clangd",
  "clang-format",
  -- shared with the agent harnesses
  "lua-language-server",
  "marksman",
  "zls",
  "taplo",
  "wgsl-analyzer",
  "shellcheck",
}
if has_go then
  vim.list_extend(
    mason_tools,
    { "goimports", "gofumpt", "golangci-lint", "delve" }
  )
end

return {
  -- nvim-lspconfig [lsp configs + enable]
  -- https://github.com/neovim/nvim-lspconfig
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      { "mason-org/mason-lspconfig.nvim", config = function() end },
    },
    opts = function()
      return {
        diagnostics = {
          underline = true,
          update_in_insert = false,
          virtual_text = {
            spacing = 4,
            source = "if_many",
            prefix = "\u{25cf}",
          },
          severity_sort = true,
          signs = {
            text = {
              [vim.diagnostic.severity.ERROR] = icons.diagnostics.Error,
              [vim.diagnostic.severity.WARN] = icons.diagnostics.Warn,
              [vim.diagnostic.severity.HINT] = icons.diagnostics.Hint,
              [vim.diagnostic.severity.INFO] = icons.diagnostics.Info,
            },
          },
        },
        inlay_hints = { enabled = true, exclude = { "vue" } },
        folds = { enabled = true },
        servers = servers(),
      }
    end,
    config = function(_, opts)
      local util = require("config.util")

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup(
          "config_basedpyright",
          { clear = true }
        ),
        pattern = "python",
        -- NOTE: vim.lsp.enable() silently failed to attach basedpyright
        -- here while a direct vim.lsp.start() works.
        desc = "Start basedpyright for python buffers",
        callback = function(args) start_basedpyright(args.buf) end,
      })

      if opts.inlay_hints.enabled then
        Snacks.util.lsp.on(
          { method = "textDocument/inlayHint" },
          function(buffer)
            if
              vim.api.nvim_buf_is_valid(buffer)
              and vim.bo[buffer].buftype == ""
              and not vim.tbl_contains(
                opts.inlay_hints.exclude,
                vim.bo[buffer].filetype
              )
            then
              vim.lsp.inlay_hint.enable(true, { bufnr = buffer })
            end
          end
        )
      end

      if opts.folds.enabled then
        Snacks.util.lsp.on({ method = "textDocument/foldingRange" }, function()
          if util.set_default("foldmethod", "expr") then
            util.set_default("foldexpr", "v:lua.vim.lsp.foldexpr()")
          end
        end)
      end

      vim.diagnostic.config(vim.deepcopy(opts.diagnostics))

      if opts.servers["*"] then vim.lsp.config("*", opts.servers["*"]) end

      local mason_all = vim.tbl_keys(
        require("mason-lspconfig.mappings").get_mason_map().lspconfig_to_package
      )
      local mason_exclude = {}

      --- Configure one server; true when mason-lspconfig should enable it.
      --- @param server string
      --- @return boolean
      local function configure(server)
        if server == "*" then return false end
        local sopts = opts.servers[server]
        sopts = sopts == true and {}
          or (not sopts) and { enabled = false }
          or sopts
        if sopts.enabled == false then
          mason_exclude[#mason_exclude + 1] = server
          return false
        end
        local use_mason = sopts.mason ~= false
          and vim.tbl_contains(mason_all, server)
        local hook = setup[server] or setup["*"]
        if hook and hook(server, sopts) then
          mason_exclude[#mason_exclude + 1] = server
        else
          vim.lsp.config(server, sopts)
          if not use_mason then vim.lsp.enable(server) end
        end
        return use_mason
      end

      local install = vim.tbl_filter(configure, vim.tbl_keys(opts.servers))
      require("mason-lspconfig").setup({
        ensure_installed = install,
        automatic_enable = { exclude = mason_exclude },
      })
    end,
  },

  -- mason.nvim [tool installer]
  -- https://github.com/mason-org/mason.nvim
  {
    "mason-org/mason.nvim",
    cmd = "Mason",
    build = ":MasonUpdate",
    opts = { ensure_installed = mason_tools },
    config = function(_, opts)
      require("mason").setup(opts)
      local mr = require("mason-registry")
      mr:on("package:install:success", function()
        -- NOTE: re-run FileType so a freshly installed server attaches.
        vim.defer_fn(
          function()
            vim.api.nvim_exec_autocmds("FileType", {
              buffer = vim.api.nvim_get_current_buf(),
              modeline = false,
            })
          end,
          100
        )
      end)
      mr.refresh(function()
        for _, tool in ipairs(opts.ensure_installed) do
          local p = mr.get_package(tool)
          if not p:is_installed() then p:install() end
        end
      end)
    end,
  },

  -- garbage-day.nvim [stop idle servers]
  -- https://github.com/zeioth/garbage-day.nvim
  -- NOTE: this laptop cannot keep clangd, basedpyright, rust-analyzer, zls,
  -- taplo and wgsl-analyzer resident; version pinned because it hooks LSP
  -- lifecycle internals. Ported from NormalNvim.
  {
    "zeioth/garbage-day.nvim",
    version = "^1.4",
    event = "LspAttach",
    opts = {
      aggressive_mode = false,
      -- cheap or restart-hostile clients: marksman and lua_ls are small and
      -- always used, zk backs the note workflow, ruff re-runs its hover
      -- patch on every attach
      excluded_lsp_clients = { "marksman", "zk", "lua_ls", "ruff" },
      grace_period = (60 * 15),
      wakeup_delay = 3000,
      notifications = false,
      retries = 3,
      timeout = 1000,
    },
  },
}
