#!/usr/bin/env bash
# Dotfiles installer: Neovim IDE setup (LSP, completion, debug, tests, Go/Python/Bash, DevOps).
# Links ~/.config/nvim -> <this repo>/nvim, so edits you make are tracked by git.
#
# Usage:
#   ./install.sh               full install (dependencies + link + plugins + tools)
#   ./install.sh --skip-deps   only link the config and install plugins/parsers/tools
#   ./install.sh --no-devops   skip kubectl/helm/k9s/lazydocker
#
# Supports macOS (Homebrew), Ubuntu/Debian/WSL, Fedora, Arch. Safe to re-run.
set -uo pipefail

SKIP_DEPS=0; DEVOPS=1
for a in "$@"; do
  case "$a" in
    --skip-deps) SKIP_DEPS=1 ;;
    --no-devops) DEVOPS=0 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a (see --help)"; exit 1 ;;
  esac
done

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
BIN="$HOME/.local/bin"
MANIFEST="${XDG_STATE_HOME:-$HOME/.local/state}/nvim-config-install.log"
OS="$(uname -s)"; ARCH="$(uname -m)"
mkdir -p "$BIN" "$(dirname "$MANIFEST")"
export PATH="$BIN:$PATH"

say()    { printf "\n\033[1;34m==> %s\033[0m\n" "$*"; }
ok()     { printf "  \033[32m✓\033[0m %s\n" "$*"; }
skip()   { printf "  \033[90m- %s\033[0m\n" "$*"; }
warn()   { printf "  \033[33m! %s\033[0m\n" "$*"; }
have()   { command -v "$1" >/dev/null 2>&1; }
record() { grep -qx "$1" "$MANIFEST" 2>/dev/null || echo "$1" >> "$MANIFEST"; }

# ================================================================ 1. dependencies
if [[ $SKIP_DEPS == 0 ]]; then
  say "1. System dependencies"
  if [[ "$OS" == "Darwin" ]]; then
    have brew || { echo "Install Homebrew first: https://brew.sh"; exit 1; }
    pkgs=(neovim git ripgrep fd lazygit node tree-sitter-cli go python bash)
    [[ $DEVOPS == 1 ]] && pkgs+=(kubernetes-cli helm k9s lazydocker)
    for p in "${pkgs[@]}"; do
      if brew list --formula "$p" >/dev/null 2>&1; then skip "$p"
      else brew install "$p" >/dev/null 2>&1 && ok "$p" || warn "could not install $p (try: brew install $p)"; fi
    done
    brew list --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1 && skip "JetBrainsMono Nerd Font" \
      || { brew install --cask font-jetbrains-mono-nerd-font >/dev/null 2>&1 && ok "JetBrainsMono Nerd Font"; }

  else
    if have apt-get; then
      sudo apt-get update -qq
      sudo apt-get install -y -qq git curl unzip tar gzip build-essential ripgrep fd-find xclip python3 python3-venv python3-pip golang
      if ! have fd && have fdfind; then ln -sf "$(command -v fdfind)" "$BIN/fd"; record fd-link; fi
    elif have dnf; then
      sudo dnf install -y git curl unzip tar gzip gcc gcc-c++ make ripgrep fd-find xclip python3 python3-pip golang
    elif have pacman; then
      sudo pacman -Syu --needed --noconfirm neovim git curl unzip base-devel ripgrep fd lazygit nodejs npm tree-sitter-cli xclip python python-pip go
    else
      warn "Unknown package manager: install git, curl, gcc, ripgrep, fd, python3, go manually"
    fi
    ok "system packages"

    case "$ARCH" in x86_64) A=x86_64; T=x64 ;; aarch64|arm64) A=arm64; T=arm64 ;; *) echo "Unsupported arch $ARCH"; exit 1 ;; esac

    # Neovim >= 0.11
    need_nvim=1
    if have nvim; then
      v="$(nvim --version | head -1 | grep -oE '[0-9]+\.[0-9]+' | head -1)"
      [[ "$(printf '%s\n0.11\n' "$v" | sort -V | head -1)" == "0.11" ]] && need_nvim=0
    fi
    if [[ $need_nvim == 1 ]]; then
      curl -fsSL -o /tmp/nvim.tar.gz "https://github.com/neovim/neovim/releases/latest/download/nvim-linux-$A.tar.gz"
      rm -rf "$HOME/.local/nvim" && mkdir -p "$HOME/.local/nvim"
      tar xzf /tmp/nvim.tar.gz -C "$HOME/.local/nvim" --strip-components=1
      ln -sf "$HOME/.local/nvim/bin/nvim" "$BIN/nvim"; record nvim; ok "Neovim (latest)"
    else skip "Neovim $v"; fi

    if ! have node; then
      curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash >/dev/null
      export NVM_DIR="$HOME/.nvm"; . "$NVM_DIR/nvm.sh"; nvm install --lts >/dev/null; record nvm; ok "Node.js (nvm)"
    else skip "node"; fi

    if ! have tree-sitter; then
      curl -fsSL "https://github.com/tree-sitter/tree-sitter/releases/latest/download/tree-sitter-linux-$T.gz" | gunzip > "$BIN/tree-sitter"
      chmod +x "$BIN/tree-sitter"; record tree-sitter; ok "tree-sitter CLI"
    else skip "tree-sitter"; fi

    if ! have lazygit; then
      v="$(curl -fsSL https://api.github.com/repos/jesseduffield/lazygit/releases/latest | grep -Po '"tag_name": *"v\K[^"]*')"
      curl -fsSL "https://github.com/jesseduffield/lazygit/releases/download/v${v}/lazygit_${v}_Linux_${A}.tar.gz" | tar xz -C "$BIN" lazygit
      record lazygit; ok "lazygit"
    else skip "lazygit"; fi

    if ! fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd"; then
      mkdir -p "$HOME/.local/share/fonts"
      curl -fsSL -o /tmp/jbm.zip https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
      unzip -oq /tmp/jbm.zip -d "$HOME/.local/share/fonts/JetBrainsMono"; fc-cache -f >/dev/null 2>&1 || true
      record font; ok "JetBrainsMono Nerd Font"
    else skip "Nerd Font"; fi

    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
      if [[ -f "$rc" ]] && ! grep -q '.local/bin' "$rc"; then
        echo 'export PATH="$HOME/.local/bin:$PATH" # added-by-nvim-config' >> "$rc"
      fi
    done
  fi
else
  say "1. Dependencies skipped (--skip-deps)"
fi
have nvim || { echo "nvim not found on PATH"; exit 1; }

# ================================================================ 2. link config
say "2. Linking $CFG -> $REPO/nvim"
if [[ -L "$CFG" && "$(readlink "$CFG")" == "$REPO/nvim" ]]; then
  skip "already linked"
else
  if [[ -e "$CFG" || -L "$CFG" ]]; then
    b="$CFG.bak-$(date +%Y%m%d-%H%M%S)"; mv "$CFG" "$b"; ok "backed up old config to $b"
  fi
  mkdir -p "$(dirname "$CFG")"; ln -s "$REPO/nvim" "$CFG"; ok "linked"
fi

# iTerm2 profile with the Nerd Font (macOS)
if [[ "$OS" == "Darwin" && -d "/Applications/iTerm.app" ]]; then
  DP="$HOME/Library/Application Support/iTerm2/DynamicProfiles"
  mkdir -p "$DP"; cp "$REPO/iterm/neovim-profile.json" "$DP/neovim-nerd-font.json"
  record iterm; ok "iTerm2 profile 'Neovim' (set it as default once in iTerm settings)"
fi

# ================================================================ 3. plugins / parsers / tools
say "3. Installing plugins"
nvim --headless "+Lazy! restore" +qa >/dev/null 2>&1 || true   # use versions pinned in lazy-lock.json
nvim --headless "+Lazy! install" +qa 2>&1 | grep -iE "error|fail" | tail -5
ok "plugins"

say "4. Installing syntax parsers"
PARSERS="'bash','c','cpp','css','diff','dockerfile','go','gomod','gosum','gowork','gotmpl','groovy','hcl','helm','html','ini','java','javascript','json','jsonnet','lua','luadoc','markdown','markdown_inline','nginx','properties','python','query','regex','requirements','rst','rust','sql','ssh_config','terraform','toml','tsx','typescript','vim','vimdoc','yaml','git_config','gitignore'"
nvim --headless "+lua require('nvim-treesitter').install({$PARSERS}):wait(900000)" +qa 2>&1 | grep -iE " error" | tail -10
ok "parsers"

say "5. Installing language servers, formatters, linters, debuggers (5-10 min on first run)"
TOOLS="lua-language-server pyright typescript-language-server html-lsp css-lsp json-lsp bash-language-server clangd gopls rust-analyzer yaml-language-server \
stylua prettierd ruff shfmt shellcheck eslint_d \
delve gofumpt goimports golangci-lint gomodifytags impl debugpy bash-debug-adapter \
dockerfile-language-server docker-compose-language-service terraform-ls helm-ls ansible-language-server hadolint tflint actionlint"
nvim --headless "+MasonInstall $TOOLS" +qa >/dev/null 2>&1 || true

# Report status (MasonInstall exits with an error if anything was already installed, so check directly)
LIST="$(printf "'%s'," $TOOLS)"
nvim --headless "+lua local r=require('mason-registry') local bad={} for _,n in ipairs({${LIST%,}}) do local ok,p=pcall(r.get_package,n) if not (ok and p:is_installed()) then table.insert(bad,n) end end io.write(#bad==0 and 'ALL_OK' or ('MISSING '..table.concat(bad,' '))) io.write('\n')" +qa 2>/dev/null | tail -1 | {
  read -r status
  if [[ "$status" == "ALL_OK" ]]; then ok "all $(wc -w <<<"$TOOLS" | tr -d ' ') tools installed"
  else warn "${status} -- they will retry when you open Neovim (watch with :Mason)"; fi
}

say "Done!"
cat <<'EOF'
  Next:
    1. Terminal font → JetBrainsMono Nerd Font
       (iTerm: Settings → Profiles → "Neovim" → Other Actions… → Set as Default)
    2. Open a new terminal and run:  nvim .
    3. Press Space to see all shortcuts.  Health check:  :checkhealth
EOF
