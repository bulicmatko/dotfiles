#!/usr/bin/env bash
#
# macOS setup: Homebrew and the Brewfile, configs, shell, SSH key, VSCode
# extensions, system settings. Asks before each step; runs everything
# without a TTY.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/lib.sh"

[ "$(uname -s)" = "Darwin" ] || fail "this script is macOS-only — use ./install.sh"

step "Homebrew and apps"
if ! command -v brew >/dev/null 2>&1 && confirm "Install Homebrew?"; then
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [ -x /usr/local/bin/brew ]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi
if command -v brew >/dev/null 2>&1 && confirm "Install the apps in the Brewfile?"; then
  trust_brew_taps
  brew bundle --file="$DOTFILES_DIR/Brewfile" || warn "brew bundle reported issues — fix them and re-run"
fi

step "Configs"
if confirm "Link the configs (zsh, git, ssh, Zed, VSCode, Warp, Claude Code, gh)?"; then
  setup_git_identity
  link_all macos
  git_local_default credential.helper osxkeychain || true
  # delta pages git diffs; set per machine so git still works without it.
  if git_local_default core.pager delta; then
    git config --file "$HOME/.gitconfig.local" interactive.diffFilter "delta --color-only"
    git config --file "$HOME/.gitconfig.local" delta.navigate true
    git config --file "$HOME/.gitconfig.local" delta.line-numbers true
  fi
fi

step "Shell"
if confirm "Set up oh-my-zsh, starship and nvm?"; then
  setup_shell
  setup_nvm
fi

step "SSH key"
if confirm "Set up the SSH key (passphrase kept in the Apple keychain)?"; then
  ensure_ssh_key
  if [ -f "$HOME/.ssh/id_ed25519" ]; then
    ssh-add --apple-use-keychain "$HOME/.ssh/id_ed25519" || warn "could not add the key to the keychain"
  fi
fi

step "VSCode extensions"
install_vscode_extensions

step "macOS settings"
if confirm "Apply macOS system settings (Dock and Finder restart)?"; then
  bash "$DOTFILES_DIR/os/macos/defaults.sh"
fi
if confirm "Set the desktop wallpaper from assets/wallpaper.jpg?"; then
  osascript -e "tell application \"System Events\" to set picture of every desktop to \"$DOTFILES_DIR/assets/wallpaper.jpg\"" >/dev/null \
    || warn "could not set the wallpaper — allow the terminal under Privacy & Security > Automation"
fi

printf '\n'
ok "macOS setup complete — open a new terminal"
