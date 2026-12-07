#!/usr/bin/env bash
#
# Linux setup (Debian/Ubuntu): apt packages, configs, shell, SSH key, VSCode
# extensions, zsh as login shell. Asks before each step; runs everything
# without a TTY.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/lib.sh"

[ "$(uname -s)" = "Linux" ] || fail "this script is Linux-only — use ./install.sh"
command -v apt-get >/dev/null || fail "Linux setup requires Debian/Ubuntu with apt-get"
selected=("${1:-linux}")
detect_sudo

# zsh, git, curl for the shell setup; keychain shares one ssh-agent across
# sessions and fzf powers Ctrl-R/Ctrl-T (both wired in zshrc).
PKGS=(zsh git curl keychain fzf)

step "Packages"
if [ "$(id -u)" -ne 0 ] && [ -z "$SUDO" ]; then
  warn "no root or sudo — install ${PKGS[*]} yourself"
elif choose packages "Install ${PKGS[*]} with apt?"; then
  $SUDO apt-get update
  $SUDO apt-get install -y "${PKGS[@]}"
fi

if choose core "Link terminal configuration (zsh, Starship, Git and SSH)?"; then
  link_core linux
  setup_git_identity
  git_local_default credential.helper cache || true
fi

if choose shell "Install shell tools (Oh My Zsh, Starship and nvm)?"; then
  setup_shell
  setup_nvm
fi

step "SSH key"
if choose ssh-key "Set up the SSH key?"; then
  ensure_ssh_key
fi

if [ "${selected[0]}" != vps ] && choose apps "Link application settings and install VS Code extensions when available?"; then
  link_apps linux
  install_vscode_extensions
fi

step "Login shell"
if choose login-shell "Make zsh the login shell?"; then
  set_default_shell_zsh
fi

save_profile "${selected[@]}"
printf '\n'
ok "Linux setup complete — log out and back in to use zsh"
