-- Go: gopls (+ staticcheck, inlay hints), goimports + gofumpt on save, golangci-lint,
-- struct tags, debugging (delve, see debug.lua) and tests (see test.lua).
local dev = require("util.dev")

-- Setup runs when lazy.nvim loads this file at startup
vim.lsp.config("gopls", {
  settings = {
    gopls = {
      gofumpt = true,
      staticcheck = true,
      usePlaceholders = true,
      completeUnimported = true,
      semanticTokens = true,
      directoryFilters = { "-.git", "-node_modules", "-vendor", "-.idea", "-.vscode" },
      analyses = { nilness = true, unusedparams = true, unusedwrite = true, useany = true, shadow = true },
      codelenses = { generate = true, test = true, tidy = true, upgrade_dependency = true, vendor = true },
      hints = {
        assignVariableTypes = true, compositeLiteralFields = true, compositeLiteralTypes = true,
        constantValues = true, functionTypeParameters = true, parameterNames = true, rangeVariableTypes = true,
      },
    },
  },
})

dev.lint({ go = { "golangcilint" } })

local function tags(action, tag)
  return function()
    if vim.fn.executable("gomodifytags") == 0 then return vim.notify("gomodifytags not installed yet (see :Mason)") end
    vim.cmd("silent! write")
    local r = vim.system({ "gomodifytags", "-file", vim.fn.expand("%:p"), "-line", tostring(vim.fn.line(".")),
      action, tag, "-transform", "snakecase", "-w" }, { text = true }):wait()
    if r.code ~= 0 then return vim.notify(r.stderr, vim.log.levels.ERROR) end
    vim.cmd("checktime")
  end
end

dev.ft_keys({ "go", "gomod" }, {
  { "<leader>rr", function() dev.run({ "go", "run", "." }, dev.root({ "go.mod" })) end, "Go run" },
  { "<leader>rb", function() dev.run({ "go", "build", "./..." }, dev.root({ "go.mod" })) end, "Go build" },
  { "<leader>rt", function() dev.run({ "go", "test", "./..." }, dev.root({ "go.mod" })) end, "Go test all" },
  { "<leader>rv", function() dev.run({ "go", "vet", "./..." }, dev.root({ "go.mod" })) end, "Go vet" },
  { "<leader>rm", function() dev.run({ "go", "mod", "tidy" }, dev.root({ "go.mod" })) end, "Go mod tidy" },
  { "<leader>rl", function() dev.run({ "golangci-lint", "run", "./..." }, dev.root({ "go.mod" })) end, "golangci-lint project" },
  { "<leader>rj", tags("-add-tags", "json"), "Add json tags (struct under cursor)" },
  { "<leader>rJ", tags("-remove-tags", "json"), "Remove json tags" },
  { "<leader>ry", tags("-add-tags", "yaml"), "Add yaml tags" },
})

vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function()
  dev.mason({ "gopls", "delve", "gofumpt", "goimports", "golangci-lint", "gomodifytags", "impl" })
  pcall(function() require("nvim-treesitter").install({ "go", "gomod", "gosum", "gowork", "gotmpl" }) end)
end })

return {

  {
    "stevearc/conform.nvim",
    optional = true,
    opts = { formatters_by_ft = { go = { "goimports", "gofumpt" } } },
  },
}
