# shellcheck shell=bash
# Shared helpers for the install scripts and bin/dotfiles-update.
# Source it, don't run it:  source "$DOTFILES_DIR/scripts/lib.sh"

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export DOTFILES_DIR

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Output and prompts
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

info() { printf '\033[34m[info]\033[0m %s\n' "$*"; }
ok()   { printf '\033[32m[ ok ]\033[0m %s\n' "$*"; }
warn() { printf '\033[33m[warn]\033[0m %s\n' "$*"; }
fail() { printf '\033[31m[fail]\033[0m %s\n' "$*" >&2; exit 1; }
step() { printf '\n\033[1;35m== %s\033[0m\n' "$*"; }

is_interactive() { [ -t 0 ] && [ -r /dev/tty ]; }

# confirm <question> — yes unless answered n. Without a TTY: yes.
confirm() {
  local reply=""
  is_interactive || return 0
  read -e -r -p "? $1 [Y/n] " reply </dev/tty 2>/dev/tty || true
  case "$reply" in n|N|no|No|NO) return 1 ;; *) return 0 ;; esac
}

# confirm_no <question> — no unless answered y. Without a TTY: no.
confirm_no() {
  local reply=""
  is_interactive || return 1
  read -e -r -p "? $1 [y/N] " reply </dev/tty 2>/dev/tty || true
  case "$reply" in y|Y|yes|Yes|YES) return 0 ;; *) return 1 ;; esac
}

# ask <question> [default] — prints the answer; Enter (or no TTY) gives the default.
ask() {
  local reply=""
  if is_interactive; then
    read -e -r -p "? $1 ${2:+[$2] }" reply </dev/tty 2>/dev/tty || true
  fi
  printf '%s' "${reply:-${2:-}}"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Platform
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# detect_target — prints macos / linux / devcontainer / unsupported.
detect_target() {
  if [ -n "${CODESPACES:-}" ] || [ -n "${REMOTE_CONTAINERS:-}" ] || [ -f /.dockerenv ]; then
    echo "devcontainer"
    return 0
  fi
  case "$(uname -s)" in
    Darwin) echo "macos" ;;
    Linux)  echo "linux" ;;
    *)      echo "unsupported" ;;
  esac
}

# detect_sudo — SUDO="sudo" when not root and sudo exists, else empty.
detect_sudo() {
  SUDO=""
  if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  fi
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Config links
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

vscode_user_dir() {
  if [ "$(uname -s)" = "Darwin" ]; then
    printf '%s' "$HOME/Library/Application Support/Code/User"
  else
    printf '%s' "$HOME/.config/Code/User"
  fi
}

# dotfiles_links <macos|linux|devcontainer> — every config file this repo
# links, as "repo-path<TAB>target" lines. Devcontainers get shell, prompt and
# git only; Warp is macOS-only.
dotfiles_links() {
  printf '%s\t%s\n' "zsh/zshrc" "$HOME/.zshrc"
  printf '%s\t%s\n' "settings/starship/starship.toml" "$HOME/.config/starship.toml"
  printf '%s\t%s\n' "git/gitconfig" "$HOME/.gitconfig"
  printf '%s\t%s\n' "git/gitignore_global" "$HOME/.gitignore_global"
  printf '%s\t%s\n' "git/gitattributes" "$HOME/.gitattributes"
  [ "$1" = "devcontainer" ] && return 0

  printf '%s\t%s\n' "ssh/config" "$HOME/.ssh/config"
  printf '%s\t%s\n' "settings/zed/settings.json" "$HOME/.config/zed/settings.json"
  printf '%s\t%s\n' "settings/zed/keymap.json" "$HOME/.config/zed/keymap.json"
  printf '%s\t%s\n' "settings/vscode/settings.json" "$(vscode_user_dir)/settings.json"
  printf '%s\t%s\n' "settings/vscode/keybindings.json" "$(vscode_user_dir)/keybindings.json"
  printf '%s\t%s\n' "settings/claude/settings.json" "$HOME/.claude/settings.json"
  printf '%s\t%s\n' "settings/claude/statusline.sh" "$HOME/.claude/statusline.sh"
  # Only gh's config.yml — hosts.yml holds auth tokens.
  printf '%s\t%s\n' "settings/gh/config.yml" "$HOME/.config/gh/config.yml"
  [ "$1" = "macos" ] || return 0

  printf '%s\t%s\n' "settings/warp/settings.toml" "$HOME/.warp/settings.toml"
  printf '%s\t%s\n' "settings/warp/themes" "$HOME/.warp/themes"
}

# link_file <repo-path> <target> — symlink, replacing an old link and moving a
# real file out of the way to <target>.backup.<timestamp>.
link_file() {
  local src="$DOTFILES_DIR/$1" dst="$2"
  mkdir -p "$(dirname "$dst")"
  if [ -L "$dst" ]; then
    [ "$(readlink "$dst")" = "$src" ] && return 0
    rm "$dst"
  elif [ -e "$dst" ]; then
    mv "$dst" "$dst.backup.$(date +%Y%m%d%H%M%S)"
    warn "moved existing $dst to $dst.backup.*"
  fi
  ln -s "$src" "$dst"
  ok "linked $dst"
}

# link_all <target> — link every config for the target, and create the
# untracked ~/.ssh/config.local that ssh/config includes.
link_all() {
  local src dst
  while IFS=$'\t' read -r src dst; do
    link_file "$src" "$dst"
  done <<EOF
$(dotfiles_links "$1")
EOF

  if [ "$1" != "devcontainer" ]; then
    chmod 700 "$HOME/.ssh"
    if [ ! -f "$HOME/.ssh/config.local" ]; then
      printf '# Machine-specific SSH hosts — not tracked in dotfiles.\n' > "$HOME/.ssh/config.local"
      ok "created ~/.ssh/config.local"
    fi
  fi
  ok "configs linked"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Homebrew
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# trust_brew_taps — Homebrew only loads packages from third-party taps
# trusted on this machine; listing a tap in the Brewfile trusts it.
trust_brew_taps() {
  local taps
  taps="$(awk '/^tap "/ { gsub(/^tap "|".*$/, ""); print }' "$DOTFILES_DIR/Brewfile")"
  [ -n "$taps" ] || return 0
  # shellcheck disable=SC2086  # one argument per tap
  brew trust --quiet --tap $taps || warn "could not trust the Brewfile taps"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Shell
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

clone_repo() {
  [ -d "$2/.git" ] || git clone --depth=1 "$1" "$2"
}

# setup_shell — oh-my-zsh and its plugins, and starship. Run after link_all:
# the oh-my-zsh installer keeps an existing ~/.zshrc.
setup_shell() {
  local installer plugins="$HOME/.oh-my-zsh/custom/plugins"

  if [ ! -d "$HOME/.oh-my-zsh" ]; then
    info "installing oh-my-zsh"
    installer="$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
      || fail "could not download oh-my-zsh"
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$installer" "" --unattended
  fi
  clone_repo https://github.com/zsh-users/zsh-autosuggestions.git "$plugins/zsh-autosuggestions"
  clone_repo https://github.com/zsh-users/zsh-syntax-highlighting.git "$plugins/zsh-syntax-highlighting"

  # starship: from the Brewfile on macOS, the official installer elsewhere.
  if ! command -v starship >/dev/null 2>&1; then
    info "installing starship"
    installer="$(curl -fsSL https://starship.rs/install.sh)" || fail "could not download starship"
    sh -c "$installer" "" -y
  fi
  ok "shell ready"
}

# setup_nvm — official installer only (nvm doesn't support Homebrew); zshrc
# loads it. Devcontainers skip it: their image brings Node.
setup_nvm() {
  local installer
  [ -s "$HOME/.nvm/nvm.sh" ] && return 0
  info "installing nvm"
  installer="$(curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh)" \
    || fail "could not download nvm"
  PROFILE=/dev/null bash -c "$installer"
}

set_default_shell_zsh() {
  local zsh_path
  zsh_path="$(command -v zsh)" || { warn "zsh not found"; return 0; }
  [ "${SHELL:-}" = "$zsh_path" ] && return 0
  if chsh -s "$zsh_path" 2>/dev/null || ${SUDO:-} chsh -s "$zsh_path" "$(id -un)" 2>/dev/null; then
    ok "default shell set to $zsh_path"
  else
    warn "could not change the default shell — run: chsh -s $zsh_path"
  fi
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Git and SSH
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# setup_git_identity — create ~/.gitconfig.local and ask once for the commit
# name and email it stores. Run before link_all: the identity already in
# ~/.gitconfig (e.g. set by Codespaces) is offered as the default.
setup_git_identity() {
  local key label value
  if [ ! -f "$HOME/.gitconfig.local" ]; then
    cp "$DOTFILES_DIR/git/gitconfig.local.template" "$HOME/.gitconfig.local"
    ok "created ~/.gitconfig.local"
  fi
  for key in user.name user.email; do
    [ -n "$(git config --file "$HOME/.gitconfig.local" "$key" || true)" ] && continue
    [ "$key" = "user.name" ] && label="Name" || label="Email"
    value="$(ask "$label for git commits:" "$(git config --global "$key" || true)")"
    if [ -n "$value" ]; then
      git config --file "$HOME/.gitconfig.local" "$key" "$value"
    else
      warn "no git $key — set it in ~/.gitconfig.local"
    fi
  done
}

# git_local_default <key> <value> — set in ~/.gitconfig.local unless this
# machine already has a value. Returns 1 when it left a value alone.
git_local_default() {
  [ -z "$(git config --file "$HOME/.gitconfig.local" "$1" || true)" ] || return 1
  git config --file "$HOME/.gitconfig.local" "$1" "$2"
}

# ensure_ssh_key — generate ~/.ssh/id_ed25519 if missing (needs a TTY for the
# passphrase) and print the public key for GitHub.
ensure_ssh_key() {
  local key="$HOME/.ssh/id_ed25519"
  [ -f "$key" ] && return 0
  if ! is_interactive; then
    warn "no SSH key at $key — run ./install.sh in a terminal to create one"
    return 0
  fi
  mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
  ssh-keygen -t ed25519 -C "$(git config user.email || id -un)" -f "$key"
  ok "add this public key at https://github.com/settings/keys :"
  cat "$key.pub"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# VSCode
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

install_vscode_extensions() {
  command -v code >/dev/null 2>&1 || return 0
  local installed extension
  installed="$(code --list-extensions 2>/dev/null || true)"
  while IFS= read -r extension; do
    case "$extension" in ''|'#'*) continue ;; esac
    printf '%s\n' "$installed" | grep -qix "$extension" \
      || code --install-extension "$extension" || warn "could not install $extension"
  done < "$DOTFILES_DIR/settings/vscode/extensions.txt"
}
