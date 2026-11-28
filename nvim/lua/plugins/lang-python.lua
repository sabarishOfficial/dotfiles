-- Python: pyright (auto-detects .venv / venv / $VIRTUAL_ENV), ruff lint + format + import sort,
-- run / test / venv shortcuts, debugging (debugpy, see debug.lua) and tests (see test.lua).
local dev = require("util.dev")

-- Python interpreter for this project: active venv, else .venv / venv / env in the project root
local function python(root)
  if vim.env.VIRTUAL_ENV then return vim.env.VIRTUAL_ENV .. "/bin/python" end
  root = root or dev.root({ "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".venv", ".git" })
  for _, d in ipairs({ ".venv", "venv", "env" }) do
    local p = root .. "/" .. d .. "/bin/python"
    if vim.uv.fs_stat(p) then return p end
  end
  return vim.fn.exepath("python3") ~= "" and vim.fn.exepath("python3") or "python3"
end
_G.UserPython = python -- also used by debug.lua / test.lua

-- Setup runs when lazy.nvim loads this file at startup
vim.lsp.config("pyright", {
  before_init = function(_, cfg)
    cfg.settings = vim.tbl_deep_extend("force", cfg.settings or {}, { python = { pythonPath = python(cfg.root_dir) } })
  end,
  settings = {
    pyright = { disableOrganizeImports = true }, -- ruff sorts imports
    python = { analysis = { typeCheckingMode = "standard", autoImportCompletions = true, useLibraryCodeForTypes = true } },
  },
})

local function root() return dev.root({ "pyproject.toml", "setup.py", "requirements.txt", ".venv", ".git" }) end
dev.ft_keys({ "python" }, {
  { "<leader>rr", function() dev.run({ python(), vim.fn.expand("%:p") }) end, "Run this file" },
  { "<leader>rt", function() dev.run({ python(), "-m", "pytest", "-q" }, root()) end, "pytest project" },
  { "<leader>rv", function() dev.run({ "python3", "-m", "venv", ".venv" }, root()) end, "Create .venv" },
  { "<leader>ri", function()
      local r = root()
      local args = vim.uv.fs_stat(r .. "/requirements.txt") and { "-r", "requirements.txt" } or { "-e", "." }
      dev.run(vim.list_extend({ python(r), "-m", "pip", "install" }, args), r)
    end, "pip install (requirements.txt / project)" },
  { "<leader>rp", function() vim.notify("Python: " .. python()) end, "Show Python interpreter" },
  { "<leader>rl", function() dev.run({ "ruff", "check", "--fix", "." }, root()) end, "ruff fix project" },
})

vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function()
  dev.mason({ "pyright", "ruff", "debugpy" })
  pcall(function() require("nvim-treesitter").install({ "python", "requirements", "toml", "rst", "ninja" }) end)
end })

return {
}
