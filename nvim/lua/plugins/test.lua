-- Test runner (neotest) for Go and Python: run nearest / file / all, see results inline
return {
  "nvim-neotest/neotest",
  dependencies = {
    "nvim-neotest/nvim-nio",
    "nvim-lua/plenary.nvim",
    "fredrikaverpil/neotest-golang",
    "nvim-neotest/neotest-python",
  },
  keys = {
    { "<leader>tt", function() require("neotest").run.run() end, desc = "Run nearest test" },
    { "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%")) end, desc = "Run tests in file" },
    { "<leader>ta", function() require("neotest").run.run(vim.uv.cwd()) end, desc = "Run all tests" },
    { "<leader>tl", function() require("neotest").run.run_last() end, desc = "Run last test" },
    { "<leader>td", function() require("neotest").run.run({ strategy = "dap" }) end, desc = "Debug nearest test" },
    { "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Test summary" },
    { "<leader>to", function() require("neotest").output.open({ enter = true, auto_close = true }) end, desc = "Test output" },
    { "<leader>tO", function() require("neotest").output_panel.toggle() end, desc = "Test output panel" },
    { "<leader>tS", function() require("neotest").run.stop() end, desc = "Stop tests" },
    { "<leader>tw", function() require("neotest").watch.toggle(vim.fn.expand("%")) end, desc = "Watch file" },
  },
  config = function()
    require("neotest").setup({
      adapters = {
        require("neotest-golang")({ runner = "go", go_test_args = { "-v", "-race", "-count=1" } }),
        require("neotest-python")({
          runner = "pytest",
          python = function() return _G.UserPython and _G.UserPython() or "python3" end,
        }),
      },
      status = { virtual_text = true },
      output = { open_on_run = false },
    })
  end,
}
