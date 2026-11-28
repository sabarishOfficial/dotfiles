# dotfiles

My Neovim IDE setup for Go, Python, Bash and DevOps work (Docker, Kubernetes, Helm, Terraform, Ansible, GitHub Actions).
Built on **Neovim 0.11+** with lazy.nvim, native LSP, blink.cmp, Treesitter, nvim-dap and neotest.

## Install

```bash
git clone https://github.com/<your-username>/dotfiles.git ~/dotfiles
cd ~/dotfiles
./install.sh
```

The installer:

1. installs dependencies (Neovim, ripgrep, fd, lazygit, Node, tree-sitter CLI, Go, Python, JetBrainsMono Nerd Font, and kubectl/helm/k9s/lazydocker);
2. **links** `~/.config/nvim` → `~/dotfiles/nvim`, after backing up any existing config;
3. installs plugins (pinned by `lazy-lock.json`), Treesitter parsers and about 35 language servers, formatters, linters and debuggers.

Supports macOS (Homebrew), Ubuntu/Debian/WSL, Fedora and Arch. It is safe to re-run.

| Option | |
|---|---|
| `--skip-deps` | Only relink and install plugins/tools (use on a machine that already has the dependencies) |
| `--no-devops` | Skip kubectl, helm, k9s and lazydocker |

**After installing**, set your terminal font to **JetBrainsMono Nerd Font**. In iTerm2: Settings → Profiles → **Neovim** → Other Actions… → *Set as Default*. That profile also makes ⌥ (Option) work as Alt, for `Alt-j/k` line moves. Then run `nvim .`.

Check health anytime with `:checkhealth`.

## Keeping it in sync

Because `~/.config/nvim` is a link to this repo, every change you make in Neovim's config is already a change in git:

```bash
cd ~/dotfiles
git add -A && git commit -m "nvim: tweak keymaps" && git push
```

On another machine, run `git pull` and then `:Lazy sync` inside Neovim. Commit `nvim/lazy-lock.json` (it's created on first run) so every machine gets the same plugin versions.

## Uninstall

```bash
./uninstall.sh             # asks before each step
./uninstall.sh --dry-run   # preview only
```

| Option | What it does |
|---|---|
| `--yes` | Removes everything the installer added without asking (Node/nvm is still always asked) |
| `--config-only` | Removes only the config link, plugins, language servers and cache |
| `--restore` | Puts back the config that was backed up during install |
| `--system` | Also offers to remove system packages (ripgrep, fd, …) |

It never deletes this repo, git, curl or compilers.

## What's inside

| Area | Plugins |
|---|---|
| Core | lazy.nvim, tokyonight, lualine, bufferline, which-key, mini.icons |
| Find / explore | snacks.nvim (picker, file tree on the left, dashboard, terminal, lazygit, notifications) |
| LSP & completion | native `vim.lsp` + nvim-lspconfig + mason, blink.cmp + friendly-snippets, lazydev, SchemaStore |
| Syntax | nvim-treesitter (main) + textobjects |
| Format / lint | conform.nvim (format on save), nvim-lint |
| Debug / test | nvim-dap + dap-ui + dap-go + dap-python, neotest (Go, pytest) |
| Git | gitsigns, lazygit |
| Editing | flash, mini.pairs/ai/surround, ts-comments, todo-comments, trouble, persistence |

Languages: Go, Python, Bash, Lua, JS/TS, HTML/CSS, JSON, YAML, C/C++, Rust, Terraform/HCL, Dockerfile, Helm, Ansible.

## Key cheat sheet (Leader = Space)

Press **Space** and wait — which-key shows everything.

**Files & search**
- `Space Space` smart find · `Space ff` files · `Space fr` recent · `Space fb` buffers
- `Space /` grep project · `Space sw` grep word · `Space e` file explorer
- `Space sr` resume last search · `Space sk` search keymaps

**Code (LSP)**
- `gd` definition · `gr` references · `gI` implementation · `gy` type def · `K` hover
- `Space ca` code action · `Space cr` rename · `Space cf` format
- `[d` / `]d` prev/next diagnostic · `Space xx` all diagnostics · `Space cs` symbols

**Completion**: `Tab`/`S-Tab` move · `Enter` accept · `Ctrl-Space` open · `Ctrl-e` close

**Editing**
- `s` + 2 chars: jump anywhere · `gcc` comment line · `gc` comment selection
- `gsa iw "` surround word with quotes · `gsd "` delete · `gsr "'` replace
- `vaf` / `vif` select function · `]f` / `[f` next/prev function
- `Alt-j/k` move line · `Ctrl-s` save · `jk` exit insert

**File tree**: `nvim .` opens it on the left · `Space e` toggle · `a` new file · `r` rename · `d` delete · `?` all keys

**Windows & buffers**: `Ctrl-h/j/k/l` move · `Space |` / `Space -` split · `Shift-h/l` prev/next buffer · `Space bd` close buffer

**Git**: `Space gg` lazygit · `]h`/`[h` hunks · `Space ghs` stage hunk · `Space ghp` preview · `Space gb` blame

**Other**: `Ctrl-/` terminal · `Space z` zen · `Space qs` restore session · `Space uf` toggle format-on-save · `Space l` plugins · `Space cm` Mason

## Go, Python, Bash

| | Go | Python | Bash |
|---|---|---|---|
| Language server | gopls (staticcheck, inlay hints, code lenses) | pyright (auto-uses `.venv` / `venv` / `$VIRTUAL_ENV`) | bash-language-server |
| Format on save | goimports + gofumpt | ruff (format + sort imports) | shfmt (2-space) |
| Lint | golangci-lint | ruff | shellcheck |
| Debug | delve | debugpy | bash-debug-adapter (needs bash 5) |
| Tests | neotest-golang | neotest-python (pytest) | — |

**`Space r` run** (depends on the file you're in)
- Go: `rr` run · `rb` build · `rt` test all · `rv` vet · `rm` mod tidy · `rl` golangci-lint · `rj`/`rJ` add/remove json tags · `ry` yaml tags
- Python: `rr` run file · `rt` pytest · `rv` create .venv · `ri` pip install · `rp` show interpreter · `rl` ruff fix
- Bash: `rr` run · `rx` chmod +x · `rc` shellcheck report · `rs` insert shebang + strict mode

**`Space t` tests**: `tt` nearest · `tf` file · `ta` all · `tl` last · `td` debug nearest · `ts` summary · `to` output · `tw` watch

**`Space d` debug**: `db` breakpoint · `dB` conditional · `dc`/`F5` start/continue · `do`/`F10` over · `di`/`F11` into · `dO` out · `dC` run to cursor · `dg` debug test under cursor · `du` UI · `de` evaluate · `dr` REPL · `dt` stop

## DevOps

Delete `devops.lua` to remove it.

| Files | You get |
|---|---|
| `Dockerfile*`, `Containerfile` | dockerls completion/hover + hadolint |
| `docker-compose*.yml`, `compose*.yaml` | compose language server (services, images, keys) |
| `k8s/`, `manifests/`, `deploy/`, `kustomize/`, `*.k8s.yaml` | Kubernetes schema validation + completion |
| Helm chart `templates/`, `values*.yaml` | helm_ls (template + values completion) |
| `*.tf`, `*.tfvars`, `*.hcl` | terraform-ls, tflint, `terraform fmt` on save |
| `playbooks/`, `roles/*/tasks/`, `site.yml` | Ansible language server (+ ansible-lint if installed) |
| `.github/workflows/*.yml` | GitHub Actions schema + actionlint |
| GitLab CI, Chart.yaml, kustomization, package.json… | SchemaStore schemas (1500+) |

Other YAML: add `# yaml-language-server: $schema=<url>` at the top to pick a schema.

**`Space o` shortcuts**

| Key | Action |
|---|---|
| `Space o k` / `Space o d` | k9s / lazydocker in a floating window |
| `Space o c` / `Space o n` | switch kube context / namespace |
| `Space o a` / `Space o D` / `Space o x` | kubectl apply / diff / delete current file |
| `Space o h` / `Space o H` | helm template (opens rendered YAML) / helm lint |
| `Space o i` / `Space o v` / `Space o p` / `Space o A` | terraform init / validate / plan / apply |
| `Space o u` / `Space o U` | docker compose up -d / down (current file) |
| `Space o b` | docker build current Dockerfile |
| `Space o e` / `Space o E` (visual) | base64 encode / decode selection (Secrets) |

## Layout

```
dotfiles/
├── install.sh / uninstall.sh
├── iterm/neovim-profile.json        iTerm2 profile with the Nerd Font
└── nvim/                            → linked to ~/.config/nvim
    ├── init.lua
    └── lua/
        ├── config/    options  keymaps  autocmds  lazy
        ├── plugins/   ui  snacks  treesitter  lsp  completion  formatting  editor
        │              lang-go  lang-python  lang-bash  debug  test  devops
        └── util/      dev.lua
```

## Customize

- **Add a language server**: add it to `servers` in `nvim/lua/plugins/lsp.lua` (names are listed in `:Mason`).
- **Add a formatter**: add it to `tools` in `lsp.lua` and to `formatters_by_ft` in `formatting.lua`.
- **Add a plugin**: create a new file in `nvim/lua/plugins/` that returns a lazy.nvim spec; it's loaded automatically.
- **Remove a module**: delete `devops.lua`, `lang-*.lua`, `debug.lua` or `test.lua`.
- **Update everything**: `:Lazy sync`, `:MasonUpdate`, `:TSUpdate`, then commit `lazy-lock.json`.
