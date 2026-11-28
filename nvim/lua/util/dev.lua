-- Small helpers shared by the language modules (lang-go, lang-python, lang-bash, debug)
local M = {}

-- Install Mason packages in the background if they're missing
function M.mason(pkgs)
  local ok, registry = pcall(require, "mason-registry")
  if not ok then return end
  registry.refresh(function()
    for _, name in ipairs(pkgs) do
      local found, pkg = pcall(registry.get_package, name)
      if found and not pkg:is_installed() then
        pcall(function() if not pkg:is_installing() then pkg:install() end end)
      end
    end
  end)
end

-- Run a command in a bottom terminal that stays open so you can read the output
function M.run(cmd, cwd)
  local bin = type(cmd) == "table" and cmd[1] or cmd
  if vim.fn.executable(bin) == 0 then
    return vim.notify(("'%s' is not installed"):format(bin), vim.log.levels.WARN)
  end
  vim.cmd("silent! wall")
  Snacks.terminal(cmd, { cwd = cwd or vim.fn.expand("%:p:h"), auto_close = false, win = { position = "bottom", height = 0.35 } })
end

-- Buffer-local keymaps for one filetype: M.ft_keys({"go"}, { {"<leader>rr", fn, "desc"}, ... })
function M.ft_keys(fts, maps)
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("user_keys_" .. fts[1], { clear = true }),
    pattern = fts,
    callback = function(ev)
      for _, m in ipairs(maps) do
        vim.keymap.set(m.mode or "n", m[1], m[2], { buffer = ev.buf, desc = m[3] })
      end
    end,
  })
end

-- Run nvim-lint linters for some filetypes, only if installed
function M.lint(by_ft)
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
    group = vim.api.nvim_create_augroup("user_lint_" .. table.concat(vim.tbl_keys(by_ft), "_"), { clear = true }),
    callback = function(ev)
      local names = by_ft[vim.bo[ev.buf].filetype]
      if not names then return end
      local ok, lint = pcall(require, "lint")
      if not ok then return end
      for _, n in ipairs(names) do
        local l = lint.linters[n]
        local cmd = type(l) == "table" and l.cmd or n
        if type(cmd) == "function" then cmd = cmd() end
        if vim.fn.executable(cmd) == 1 then lint.try_lint(n) end
      end
    end,
  })
end

function M.root(markers) return vim.fs.root(0, markers) or vim.fn.expand("%:p:h") end

return M
