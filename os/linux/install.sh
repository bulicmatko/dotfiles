#!/usr/bin/env bash
#
# Linux setup (Debian/Ubuntu): apt packages, configs, shell, SSH key, VSCode
# extensions, zsh as login shell. Asks before each step; runs everything
# without a TTY.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/lib.sh"

[ "$(uname -s)" = "Linux" ] || fail "this script is Linux-only — use ./install.sh"
detect_sudo

# zsh, git, curl for the shell setup; keychain shares one ssh-agent across
# sessions and fzf powers Ctrl-R/Ctrl-T (both wired in zshrc).
PKGS=(zsh git curl keychain fzf)

step "Packages"
if [ "$(id -u)" -ne 0 ] && [ -z "$SUDO" ]; then
  warn "no root or sudo — install ${PKGS[*]} yourself"
elif confirm "Install ${PKGS[*]} with apt?"; then
  $SUDO apt-get update
  $SUDO apt-get install -y "${PKGS[@]}"
fi

step "Configs"
if confirm "Link the configs (zsh, git, ssh, Zed, VSCode, Claude Code, gh)?"; then
  setup_git_identity
  link_all linux
  git_local_default credential.helper cache || true
fi

step "Shell"
if confirm "Set up oh-my-zsh, starship and nvm?"; then
  setup_shell
  setup_nvm
fi

step "SSH key"
if confirm "Set up the SSH key?"; then
  ensure_ssh_key
fi

step "VSCode extensions"
install_vscode_extensions

step "Login shell"
if confirm "Make zsh the login shell?"; then
  set_default_shell_zsh
fi

printf '\n'
ok "Linux setup complete — log out and back in to use zsh"
