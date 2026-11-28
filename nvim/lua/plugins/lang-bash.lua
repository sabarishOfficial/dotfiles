-- Bash / shell: bash-language-server (with shellcheck), shfmt on save (2-space indent),
-- run / chmod shortcuts, debugging (bash-debug-adapter, see debug.lua).
local dev = require("util.dev")

-- Setup runs when lazy.nvim loads this file at startup
vim.lsp.config("bashls", {
  filetypes = { "sh", "bash", "zsh" },
  settings = { bashIde = { globPattern = "*@(.sh|.inc|.bash|.command)", shfmt = { caseIndent = true } } },
})

-- Extension-less scripts with a shell shebang (e.g. ./deploy) → sh
vim.filetype.add({
  extension = { bash = "sh", command = "sh" },
  filename = { [".bashrc"] = "sh", [".bash_profile"] = "sh", [".bash_aliases"] = "sh", [".envrc"] = "sh" },
})

dev.lint({ bash = { "shellcheck" } })

dev.ft_keys({ "sh", "bash", "zsh" }, {
  { "<leader>rr", function()
      local f = vim.fn.expand("%:p")
      local shell = vim.bo.filetype == "zsh" and "zsh" or "bash"
      dev.run({ shell, f })
    end, "Run this script" },
  { "<leader>rx", function()
      vim.fn.system({ "chmod", "+x", vim.fn.expand("%:p") })
      vim.notify("chmod +x " .. vim.fn.expand("%:t"))
    end, "Make executable" },
  { "<leader>rc", function() dev.run({ "shellcheck", "-x", vim.fn.expand("%:p") }) end, "ShellCheck report" },
  { "<leader>rs", function()
      if vim.fn.getline(1):match("^#!") then return vim.notify("Shebang already present") end
      vim.api.nvim_buf_set_lines(0, 0, 0, false, { "#!/usr/bin/env bash", "set -euo pipefail", "" })
    end, "Insert bash shebang + strict mode" },
})

vim.api.nvim_create_autocmd("User", { pattern = "VeryLazy", once = true, callback = function()
  dev.mason({ "bash-language-server", "shellcheck", "shfmt", "bash-debug-adapter" })
end })

return {

  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = { sh = { "shfmt" }, bash = { "shfmt" } },
      formatters = { shfmt = { prepend_args = { "-i", "2", "-ci", "-bn" } } },
    },
  },
}
