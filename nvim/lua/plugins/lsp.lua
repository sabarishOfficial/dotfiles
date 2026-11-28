-- LSP: language servers installed automatically by Mason, wired up with Neovim's native LSP.
-- Add/remove servers in `servers` below. Find names with :Mason
local servers = {
  lua_ls = {
    settings = {
      Lua = {
        workspace = { checkThirdParty = false },
        completion = { callSnippet = "Replace" },
        hint = { enable = true },
      },
    },
  },
  pyright = {},
  ts_ls = {},
  html = {},
  cssls = {},
  jsonls = {},
  bashls = {},
  clangd = {},
  gopls = {},
  rust_analyzer = {},
  yamlls = {},
}

-- Formatters / linters Mason should also install (used by conform.nvim / nvim-lint)
local tools = { "stylua", "prettierd", "ruff", "shfmt", "shellcheck", "eslint_d" }

return {
  -- Lua LSP knows about Neovim's API when editing this config
  {
    "folke/lazydev.nvim",
    ft = "lua",
    opts = { library = { { path = "${3rd}/luv/library", words = { "vim%.uv" } }, "snacks.nvim" } },
  },

  { "mason-org/mason.nvim", cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall" }, keys = { { "<leader>cm", "<cmd>Mason<CR>", desc = "Mason" } },
    opts = { ui = { border = "rounded" } } },

  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "mason-org/mason-lspconfig.nvim",
      "WhoIsSethDaniel/mason-tool-installer.nvim",
      "saghen/blink.cmp",
    },
    config = function()
      -- Keymaps attached whenever a language server connects to a buffer
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("user_lsp_attach", { clear = true }),
        callback = function(ev)
          local map = function(keys, fn, desc, mode)
            vim.keymap.set(mode or "n", keys, fn, { buffer = ev.buf, desc = "LSP: " .. desc })
          end
          map("K", vim.lsp.buf.hover, "Hover docs")
          map("<leader>ca", vim.lsp.buf.code_action, "Code action", { "n", "v" })
          map("<leader>cr", vim.lsp.buf.rename, "Rename symbol")
          map("<C-k>", vim.lsp.buf.signature_help, "Signature help", "i")

          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client:supports_method("textDocument/inlayHint") then
            vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
          end
        end,
      })

      -- Pass blink.cmp's completion capabilities to every server
      local capabilities = require("blink.cmp").get_lsp_capabilities()
      vim.lsp.config("*", { capabilities = capabilities })
      for name, cfg in pairs(servers) do
        vim.lsp.config(name, cfg)
      end

      require("mason").setup()
      require("mason-tool-installer").setup({ ensure_installed = tools })
      require("mason-lspconfig").setup({
        ensure_installed = vim.tbl_keys(servers),
        automatic_enable = true, -- calls vim.lsp.enable() for every installed server
      })
    end,
  },
}
