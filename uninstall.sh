#!/usr/bin/env bash
# Complete uninstaller for this Neovim config.
#
# Usage:
#   ./uninstall.sh                 # interactive: asks before each step
#   ./uninstall.sh --yes           # remove everything this config installed, no questions
#   ./uninstall.sh --config-only   # remove only config link/plugins/cache, keep nvim & tools
#   ./uninstall.sh --restore       # also restore your newest pre-install backup
#   ./uninstall.sh --system        # also offer to remove system packages (ripgrep, fd, ...)
#   ./uninstall.sh --dry-run       # show what would be removed, change nothing
#
# Never touches: this dotfiles repo, git, curl, gcc/build tools, or anything outside the paths below.
set -uo pipefail

YES=0; CONFIG_ONLY=0; RESTORE=0; SYSTEM=0; DRY=0
for a in "$@"; do
  case "$a" in
    -y|--yes) YES=1 ;;
    --config-only) CONFIG_ONLY=1 ;;
    --restore) RESTORE=1 ;;
    --system) SYSTEM=1 ;;
    -n|--dry-run) DRY=1 ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Unknown option: $a (see --help)"; exit 1 ;;
  esac
done

CFG="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/nvim"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/nvim"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/nvim"
BIN="$HOME/.local/bin"
MANIFEST="${XDG_STATE_HOME:-$HOME/.local/state}/nvim-config-install.log"
OS="$(uname -s)"

say()  { printf "\n\033[1;34m==> %s\033[0m\n" "$*"; }
ok()   { printf "  \033[32m✓\033[0m %s\n" "$*"; }
skip() { printf "  \033[90m- %s\033[0m\n" "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
installed_by_us() { [[ -f "$MANIFEST" ]] && grep -qx "$1" "$MANIFEST"; }

ask() {  # ask "question" -> 0 if yes
  [[ $YES == 1 ]] && return 0
  local r; read -r -p "  $1 [y/N] " r </dev/tty 2>/dev/null || { echo; return 1; }
  [[ "$r" =~ ^[Yy] ]]
}

rm_path() {  # rm_path <path> <label>
  local p="$1" label="$2"
  if [[ -e "$p" || -L "$p" ]]; then
    if [[ $DRY == 1 ]]; then ok "[dry-run] would remove $label ($p)"
    else rm -rf -- "$p" && ok "Removed $label ($p)"; fi
  else
    skip "$label not found"
  fi
}

# Running from inside ~/.config/nvim? Copy ourselves out first so deletion is safe.
SELF="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
if [[ "$SELF" == "$CFG"/* && -z "${NVIM_UNINSTALL_RELAUNCHED:-}" ]]; then
  TMP="$(mktemp /tmp/nvim-uninstall.XXXXXX.sh)"
  cp "$SELF" "$TMP"
  cd "$HOME"
  NVIM_UNINSTALL_RELAUNCHED=1 exec bash "$TMP" "$@"
fi

if pgrep -x nvim >/dev/null 2>&1; then
  echo "Neovim is still running. Close all nvim windows first, then re-run."
  exit 1
fi

say "Neovim config uninstaller"
[[ $DRY == 1 ]] && echo "  (dry run: nothing will be changed)"
[[ -f "$MANIFEST" ]] && echo "  Found install record: $MANIFEST" \
                     || echo "  No install record found; will only remove tools from ~/.local after asking."

# ---------------------------------------------------------------- 1. config, plugins, LSPs, cache
say "Step 1: config, plugins, language servers, undo history, cache"
[[ -L "$CFG" ]] && echo "  $CFG is a link to $(readlink "$CFG"): only the link is removed, your dotfiles repo is kept."
echo "  This deletes: $CFG, $DATA (plugins + Mason LSPs + parsers), $STATE, $CACHE"
if ask "Remove all of these?"; then
  rm_path "$CFG"   "config"
  rm_path "$DATA"  "plugins, Mason tools, treesitter parsers"
  rm_path "$STATE" "state (undo history, sessions, logs)"
  rm_path "$CACHE" "cache"
else
  skip "kept config and data"
fi

# ---------------------------------------------------------------- 2. restore backup
mapfile -t BACKUPS < <(ls -1d "$CFG".bak-* 2>/dev/null | sort -r)
if [[ ${#BACKUPS[@]} -gt 0 ]]; then
  say "Step 2: previous config backups"
  printf "  %s\n" "${BACKUPS[@]}"
  if [[ $RESTORE == 1 ]] || { [[ $YES == 0 ]] && ask "Restore the newest backup (${BACKUPS[0]##*/})?"; }; then
    if [[ -e "$CFG" ]]; then
      echo "  $CFG still exists; skipping restore (remove it in step 1 first)."
    elif [[ $DRY == 1 ]]; then ok "[dry-run] would restore ${BACKUPS[0]} -> $CFG"
    else mv "${BACKUPS[0]}" "$CFG" && ok "Restored ${BACKUPS[0]##*/} to $CFG"; fi
  fi
  if ask "Delete the remaining backup folders?"; then
    for b in "${BACKUPS[@]}"; do [[ -e "$b" ]] && rm_path "$b" "backup"; done
  fi
fi

[[ $CONFIG_ONLY == 1 ]] && { say "Done (config only)."; exit 0; }

# ---------------------------------------------------------------- 3. tools installed to ~/.local
say "Step 3: tools the installer put in ~/.local"

maybe_rm_tool() {  # maybe_rm_tool <manifest-key> <label> <paths...>
  local key="$1" label="$2"; shift 2
  local exists=0; for p in "$@"; do [[ -e "$p" || -L "$p" ]] && exists=1; done
  [[ $exists == 0 ]] && { skip "$label not found in ~/.local"; return; }
  if installed_by_us "$key"; then
    ask "Remove $label?" && for p in "$@"; do rm_path "$p" "$label"; done
  else
    # Not recorded as ours: never remove with --yes, only on an explicit answer
    if [[ $YES == 0 ]] && ask "$label exists but wasn't recorded as installed by this config. Remove anyway?"; then
      for p in "$@"; do rm_path "$p" "$label"; done
    else skip "kept $label"; fi
  fi
}

maybe_rm_tool nvim        "Neovim binary"      "$BIN/nvim" "$HOME/.local/nvim"
maybe_rm_tool tree-sitter "tree-sitter CLI"    "$BIN/tree-sitter"
maybe_rm_tool lazygit     "lazygit"            "$BIN/lazygit"
maybe_rm_tool fd-link     "fd -> fdfind link"  "$BIN/fd"
maybe_rm_tool font        "JetBrainsMono Nerd Font" "$HOME/.local/share/fonts/JetBrainsMono"
maybe_rm_tool iterm       "iTerm2 'Neovim' profile" "$HOME/Library/Application Support/iTerm2/DynamicProfiles/neovim-nerd-font.json"
[[ $DRY == 0 ]] && have fc-cache && fc-cache -f >/dev/null 2>&1

# nvm + Node: lots of other software depends on Node, so always ask, even with --yes
if [[ -d "$HOME/.nvm" ]] && installed_by_us nvm; then
  echo "  nvm/Node.js was installed by this config. Other projects may use it."
  YES_SAVE=$YES; YES=0
  if ask "Remove nvm and all Node versions in ~/.nvm?"; then
    rm_path "$HOME/.nvm" "nvm + Node.js"
    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$HOME/.profile"; do
      [[ -f "$rc" && $DRY == 0 ]] && sed -i.nvim-uninstall.bak '/NVM_DIR/d;/nvm\.sh/d;/bash_completion/d' "$rc" \
        && ok "Cleaned nvm lines from $rc (backup: $rc.nvim-uninstall.bak)"
    done
  fi
  YES=$YES_SAVE
fi

# ---------------------------------------------------------------- 4. shell rc PATH line
say "Step 4: shell PATH line added by the installer"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [[ -f "$rc" ]] && grep -q "# added-by-nvim-config" "$rc"; then
    if [[ -n "$(ls -A "$BIN" 2>/dev/null)" ]]; then
      skip "$rc: kept PATH line (~/.local/bin still has other programs)"
    elif ask "Remove the ~/.local/bin PATH line from $rc?"; then
      [[ $DRY == 1 ]] && ok "[dry-run] would edit $rc" \
        || { sed -i.nvim-uninstall.bak '/# added-by-nvim-config/d' "$rc"; ok "Cleaned $rc"; }
    fi
  else
    skip "$rc: nothing to clean"
  fi
done

# ---------------------------------------------------------------- 5. system packages (opt-in)
if [[ $SYSTEM == 1 ]]; then
  say "Step 5: system packages (opt-in)"
  echo "  These may be used by other programs. git, curl and compilers are never removed."
  YES_SAVE=$YES; YES=0   # always confirm system package removal
  if [[ "$OS" == "Darwin" ]] && have brew; then
    ask "brew uninstall neovim ripgrep fd lazygit tree-sitter-cli + Nerd Font?" && [[ $DRY == 0 ]] && \
      { brew uninstall neovim ripgrep fd lazygit tree-sitter-cli 2>/dev/null; brew uninstall --cask font-jetbrains-mono-nerd-font 2>/dev/null; ok "Homebrew packages removed"; }
  elif have apt-get; then
    ask "sudo apt-get remove ripgrep fd-find xclip?" && [[ $DRY == 0 ]] && \
      { sudo apt-get remove -y ripgrep fd-find xclip && sudo apt-get autoremove -y; ok "apt packages removed"; }
  elif have dnf; then
    ask "sudo dnf remove ripgrep fd-find xclip?" && [[ $DRY == 0 ]] && \
      { sudo dnf remove -y ripgrep fd-find xclip; ok "dnf packages removed"; }
  elif have pacman; then
    ask "sudo pacman -Rns neovim ripgrep fd lazygit tree-sitter-cli xclip?" && [[ $DRY == 0 ]] && \
      { sudo pacman -Rns --noconfirm neovim ripgrep fd lazygit tree-sitter-cli xclip; ok "pacman packages removed"; }
  fi
  YES=$YES_SAVE
fi

# ---------------------------------------------------------------- done
[[ $DRY == 0 && -f "$MANIFEST" && ! -e "$DATA" ]] && rm -f "$MANIFEST"
say "Uninstall complete."
have nvim && echo "  Note: 'nvim' is still on your PATH at $(command -v nvim) (system install, not removed)."
echo "  Open a new terminal so PATH changes take effect."
[[ -n "${NVIM_UNINSTALL_RELAUNCHED:-}" ]] && rm -f "$0"
