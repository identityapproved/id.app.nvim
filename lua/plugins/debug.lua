-- Debug
-- Debug adapter client, its UI and adapter installs. Adapted from LazyVim
-- 16.0.3 extras/dap/core.lua (Apache-2.0, https://github.com/LazyVim/LazyVim).

--    Sections:
--      -> nvim-dap            [debugger]
--      -> nvim-dap-ui         [debugger ui]
--      -> mason-nvim-dap      [adapter installs]

return {
  -- nvim-dap [debugger]
  -- https://github.com/mfussenegger/nvim-dap
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      { "theHamsta/nvim-dap-virtual-text", opts = {} },
    },
    config = function()
      require("mason-nvim-dap").setup(
        require("config.util").get_plugin_opts("mason-nvim-dap.nvim")
      )

      vim.api.nvim_set_hl(
        0,
        "DapStoppedLine",
        { default = true, link = "Visual" }
      )
      for name, sign in pairs(require("config.icons").icons.dap) do
        sign = type(sign) == "table" and sign or { sign }
        vim.fn.sign_define("Dap" .. name, {
          text = sign[1],
          texthl = sign[2] or "DiagnosticInfo",
          linehl = sign[3],
          numhl = sign[3],
        })
      end

      -- launch.json may carry comments
      local json = require("plenary.json")
      require("dap.ext.vscode").json_decode = function(str)
        return vim.json.decode(json.json_strip_comments(str))
      end
    end,
  },

  -- nvim-dap-ui [debugger ui]
  -- https://github.com/rcarriga/nvim-dap-ui
  {
    "rcarriga/nvim-dap-ui",
    dependencies = { "nvim-neotest/nvim-nio" },
    opts = {},
    config = function(_, opts)
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup(opts)
      dap.listeners.after.event_initialized["dapui_config"] = function()
        dapui.open({})
      end
      dap.listeners.before.event_terminated["dapui_config"] = function()
        dapui.close({})
      end
      dap.listeners.before.event_exited["dapui_config"] = function()
        dapui.close({})
      end
    end,
  },

  -- mason-nvim-dap [adapter installs]
  -- https://github.com/jay-babu/mason-nvim-dap.nvim
  {
    "jay-babu/mason-nvim-dap.nvim",
    dependencies = "mason-org/mason.nvim",
    cmd = { "DapInstall", "DapUninstall" },
    opts = {
      automatic_installation = true,
      -- python: nvim-dap-python (python.lua) configures the adapter
      handlers = { python = function() end },
      ensure_installed = {},
    },
    -- set up from nvim-dap's config
    config = function() end,
  },
}
