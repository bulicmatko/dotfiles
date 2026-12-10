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

ask() {
  local reply=""
  if is_interactive; then
    read -e -r -p "? $1 " reply </dev/tty 2>/dev/tty || true
  fi
  printf '%s' "$reply"
}

confirm() {
  local default="$2" hint='[Y/n]'
  [ "$default" = no ] && hint='[y/N]'
  case "$(ask "$1 $hint")" in
    y|Y|yes|Yes|YES) return 0 ;;
    n|N|no|No|NO) return 1 ;;
    *) [ "$default" = yes ] ;;
  esac
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Platform
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

# First line is the installed profile. Remaining lines are selected setup choices.
profile_file="$HOME/.config/dotfiles/profile"
choose() {
  local group="$1" prompt="$2" default=yes
  if [ -f "$profile_file" ] && [ "$(head -n 1 "$profile_file")" = "${selected[0]}" ] &&
     ! grep -Fxq "$group" "$profile_file"; then
    default=no
  fi
  confirm "$prompt" "$default" || return 1
  selected+=("$group")
}

save_profile() {
  local tmp
  mkdir -p "$(dirname "$profile_file")"
  tmp="$(mktemp "${profile_file}.XXXXXX")"
  printf '%s\n' "$@" > "$tmp"
  mv -f "$tmp" "$profile_file"
}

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

# A live link can identify its checkout by the managed file header. For a
# moved checkout, the config and zsh links still name the same old root.
managed_link() {
  local link="$1" source="$2" target
  [ -L "$link" ] || return 1
  target="$(readlink "$link")"
  if [ -f "$link" ]; then
    [ "$link" -ef "$DOTFILES_DIR/$source" ] ||
      [ "$(head -n 1 "$link")" = "$(head -n 1 "$DOTFILES_DIR/$source")" ]
  else
    case "$target" in
      /*/"$source")
        local root="${target%/"$source"}"
        [ "$(readlink "$HOME/.zshrc" || true)" = "$root/zsh/zshrc" ] ;;
      *) return 1 ;;
    esac
  fi
}

link_core() {
  local ssh_config="$HOME/.ssh/config" ssh_local="$HOME/.ssh/config.local"
  local move_ssh=false
  if [ "$1" != devcontainer ]; then
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    if { [ -e "$ssh_config" ] || [ -L "$ssh_config" ]; } &&
       ! managed_link "$ssh_config" ssh/config; then
      if [ -e "$ssh_local" ] || [ -L "$ssh_local" ]; then
        fail "Reconcile $ssh_config and $ssh_local before linking SSH. Both files were preserved."
      fi
      move_ssh=true
    fi
  fi
  preserve_git_config
  if "$move_ssh"; then mv "$ssh_config" "$ssh_local"; fi

  link_file "zsh/zshrc" "$HOME/.zshrc"
  link_file "settings/starship/starship.toml" "$HOME/.config/starship.toml"
  link_file "git/gitconfig" "$HOME/.gitconfig"
  link_file "git/gitignore_global" "$HOME/.gitignore_global"
  link_file "git/gitattributes" "$HOME/.gitattributes"
  [ "$1" = "devcontainer" ] && return 0

  link_file "ssh/config" "$ssh_config"
  if [ ! -e "$ssh_local" ] && [ ! -L "$ssh_local" ]; then
    printf '# Machine-specific SSH hosts — not tracked in dotfiles.\n' > "$ssh_local"
    ok "created ~/.ssh/config.local"
  fi
}

link_apps() {
  local vscode="$HOME/.config/Code/User"
  if [ "$1" = macos ]; then vscode="$HOME/Library/Application Support/Code/User"; fi
  link_file "settings/zed/settings.json" "$HOME/.config/zed/settings.json"
  link_file "settings/zed/keymap.json" "$HOME/.config/zed/keymap.json"
  link_file "settings/vscode/settings.json" "$vscode/settings.json"
  link_file "settings/vscode/keybindings.json" "$vscode/keybindings.json"
  link_file "settings/claude/settings.json" "$HOME/.claude/settings.json"
  link_file "settings/claude/statusline.sh" "$HOME/.claude/statusline.sh"
  # Only gh's config.yml — hosts.yml holds auth tokens.
  link_file "settings/gh/config.yml" "$HOME/.config/gh/config.yml"
  [ "$1" = "macos" ] || return 0

  link_file "settings/warp/settings.toml" "$HOME/.warp/settings.toml"
  link_file "settings/warp/themes" "$HOME/.warp/themes"
  link_file "settings/hammerspoon/init.lua" "$HOME/.hammerspoon/init.lua"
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
  brew trust --quiet --tap $taps || fail "could not trust the Brewfile taps"
}

# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -
# Shell
# - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - - -

clone_repo() {
  [ -d "$2/.git" ] || git clone --depth=1 "$1" "$2"
}

# setup_shell — oh-my-zsh and its plugins, and starship. Run after link_core:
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

# Keep the original in the same directory so its relative includes still work.
preserve_git_config() {
  local current="$HOME/.gitconfig" previous="$HOME/.gitconfig.previous"
  local managed="$DOTFILES_DIR/git/gitconfig" moved=false
  if { [ -e "$current" ] || [ -L "$current" ]; } &&
     ! managed_link "$current" git/gitconfig && ! cmp -s "$current" "$managed"; then
    if [ -e "$previous" ] || [ -L "$previous" ]; then
      fail "Reconcile $current and $previous before linking Git. Both files were preserved."
    fi
    mv "$current" "$previous"
    moved=true
  fi
  # Read the complete include chain before replacing the active config.
  if ! git config --file "$managed" --includes --list >/dev/null; then
    if "$moved"; then mv "$previous" "$current"; fi
    fail "Could not read the proposed Git config; check its include chain."
  fi
}

# Store prompted defaults below preserved conditional identities in Git precedence.
setup_git_identity() {
  local key label value
  if [ ! -f "$HOME/.gitconfig.local" ]; then
    cp "$DOTFILES_DIR/git/gitconfig.local.template" "$HOME/.gitconfig.local"
    ok "created ~/.gitconfig.local"
  fi
  for key in user.name user.email; do
    [ "$key" = "user.name" ] && label="Name" || label="Email"
    # Resolve global identity outside a worktree so a per-repository value
    # cannot suppress the prompt for a machine-wide default.
    [ -n "$(git -C / config --global --includes "$key" || true)" ] && continue
    value="$(ask "$label for git commits:")"
    if [ -n "$value" ]; then
      git config --file "$HOME/.gitconfig.identity" "$key" "$value"
    else
      warn "no git $key — set it in ~/.gitconfig.identity"
    fi
  done
}

# git_local_default <key> <value> — set in ~/.gitconfig.local unless this
# machine already has a value. Returns 1 when it left a value alone.
git_local_default() {
  [ -z "$(git config --global --includes "$1" || true)" ] || return 1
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
      || code --install-extension "$extension" || fail "could not install $extension"
  done < "$DOTFILES_DIR/settings/vscode/extensions.txt"
}
