-- blink.cmp: fast autocompletion (LSP, snippets, paths, buffer words)
return {
  "saghen/blink.cmp",
  version = "1.*",           -- uses prebuilt fuzzy-matcher binary
  event = { "InsertEnter", "CmdlineEnter" },
  dependencies = { "rafamadriz/friendly-snippets" },
  opts = {
    -- <Tab>/<S-Tab> to move, <CR> to accept, <C-space> to open, <C-e> to close
    keymap = {
      preset = "enter",
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
    },
    appearance = { nerd_font_variant = "mono" },
    completion = {
      list = { selection = { preselect = true, auto_insert = false } },
      menu = { border = "rounded", draw = { treesitter = { "lsp" } } },
      documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
      ghost_text = { enabled = true },
    },
    signature = { enabled = true, window = { border = "rounded" } },
    sources = {
      default = { "lazydev", "lsp", "path", "snippets", "buffer" },
      providers = {
        lazydev = { name = "LazyDev", module = "lazydev.integrations.blink", score_offset = 100 },
      },
    },
    cmdline = { completion = { menu = { auto_show = true } } },
    fuzzy = { implementation = "prefer_rust_with_warning" },
  },
}
