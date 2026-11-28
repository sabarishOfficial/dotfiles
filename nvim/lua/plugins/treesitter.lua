-- Treesitter: accurate syntax highlighting, indentation and text objects.
-- Uses the modern `main` branch (required for Neovim 0.11+/0.12).
local parsers = {
  "bash", "c", "cpp", "css", "diff", "dockerfile", "go", "html", "java", "javascript",
  "json", "lua", "luadoc", "markdown", "markdown_inline", "python", "query", "regex",
  "rust", "sql", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install(parsers)

      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match)
          if not lang or not vim.treesitter.language.add(lang) then return end
          pcall(vim.treesitter.start, ev.buf, lang)
          vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end,
      })
    end,
  },

  -- Function/class text objects: vaf, dif, ]f [f ...
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = "VeryLazy",
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = { lookahead = true },
        move = { set_jumps = true },
      })
      local sel = require("nvim-treesitter-textobjects.select")
      local mv = require("nvim-treesitter-textobjects.move")
      local objs = { f = "function", c = "class", a = "parameter" }
      for key, obj in pairs(objs) do
        vim.keymap.set({ "x", "o" }, "a" .. key, function() sel.select_textobject("@" .. obj .. ".outer", "textobjects") end, { desc = "Around " .. obj })
        vim.keymap.set({ "x", "o" }, "i" .. key, function() sel.select_textobject("@" .. obj .. ".inner", "textobjects") end, { desc = "Inside " .. obj })
        vim.keymap.set({ "n", "x", "o" }, "]" .. key, function() mv.goto_next_start("@" .. obj .. ".outer", "textobjects") end, { desc = "Next " .. obj })
        vim.keymap.set({ "n", "x", "o" }, "[" .. key, function() mv.goto_previous_start("@" .. obj .. ".outer", "textobjects") end, { desc = "Prev " .. obj })
      end
    end,
  },
}
