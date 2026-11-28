-- Debugging (nvim-dap) for Go (delve), Python (debugpy) and Bash (bash-debug-adapter)
local mason = vim.fn.stdpath("data") .. "/mason/packages"

vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function()
  pcall(function()
    require("which-key").add({
      { "<leader>d", group = "debug" }, { "<leader>t", group = "test" }, { "<leader>r", group = "run (go/python/bash)" },
    })
  end)
end })

return {
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      { "rcarriga/nvim-dap-ui", dependencies = { "nvim-neotest/nvim-nio" } },
      { "theHamsta/nvim-dap-virtual-text", opts = {} },
      "leoluz/nvim-dap-go",
      "mfussenegger/nvim-dap-python",
    },
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle breakpoint" },
      { "<leader>dB", function() require("dap").set_breakpoint(vim.fn.input("Condition: ")) end, desc = "Conditional breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Start / continue" },
      { "<F5>", function() require("dap").continue() end, desc = "Debug: continue" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Step into" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<leader>do", function() require("dap").step_over() end, desc = "Step over" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<leader>dO", function() require("dap").step_out() end, desc = "Step out" },
      { "<leader>dC", function() require("dap").run_to_cursor() end, desc = "Run to cursor" },
      { "<leader>dl", function() require("dap").run_last() end, desc = "Run last" },
      { "<leader>dt", function() require("dap").terminate() end, desc = "Terminate" },
      { "<leader>dr", function() require("dap").repl.toggle() end, desc = "REPL" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Debug UI" },
      { "<leader>dg", function()
          local ft = vim.bo.filetype
          if ft == "go" then require("dap-go").debug_test()
          elseif ft == "python" then require("dap-python").test_method()
          else vim.notify("Debug test: Go or Python only") end
        end, desc = "Debug test under cursor" },
      { "<leader>de", function() require("dapui").eval() end, desc = "Evaluate", mode = { "n", "x" } },
    },
    config = function()
      local dap, dapui = require("dap"), require("dapui")
      dapui.setup()
      dap.listeners.after.event_initialized.dapui = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui = function() dapui.close() end
      dap.listeners.before.event_exited.dapui = function() dapui.close() end

      vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
      vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
      vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })

      -- Go (delve). Also: <leader>dg debugs the Go test under the cursor
      require("dap-go").setup()

      -- Python (debugpy from Mason), runs with your project's venv
      local debugpy = mason .. "/debugpy/venv/bin/python"
      require("dap-python").setup(vim.uv.fs_stat(debugpy) and debugpy or "python3")
      require("dap-python").resolve_python = function() return _G.UserPython and _G.UserPython() or "python3" end

      -- Bash (bash-debug-adapter). Needs bash 5 on macOS: brew install bash
      local bda = mason .. "/bash-debug-adapter"
      dap.adapters.bashdb = { type = "executable", command = bda .. "/bash-debug-adapter", name = "bashdb" }
      dap.configurations.sh = {
        {
          type = "bashdb", request = "launch", name = "Debug this script", showDebugOutput = true,
          pathBashdb = bda .. "/extension/bashdb_dir/bashdb", pathBashdbLib = bda .. "/extension/bashdb_dir",
          trace = true, file = "${file}", program = "${file}", cwd = "${workspaceFolder}",
          pathCat = "cat", pathBash = vim.fn.exepath("bash"), pathMkfifo = "mkfifo", pathPkill = "pkill",
          args = {}, argsString = "", env = {}, terminalKind = "integrated",
        },
      }
      dap.configurations.bash = dap.configurations.sh
    end,
  },

}
