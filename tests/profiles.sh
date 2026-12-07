#!/usr/bin/env bash
set -euo pipefail
source "$(cd "$(dirname "$0")/.." && pwd)/scripts/lib.sh"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
for profile in macos linux vps devcontainer; do
  export HOME="$sandbox/$profile"
  mkdir -p "$HOME/.ssh"
  printf 'Host private-box\n  HostName preserved.example\n' > "$HOME/.ssh/config"
  for _ in 1 2; do
    link_core "$profile"
    case "$profile" in macos|linux) link_apps "$profile" ;; esac
  done
  test -L "$HOME/.zshrc"
  test -L "$HOME/.gitconfig"
  case "$profile" in
    devcontainer) test ! -L "$HOME/.ssh/config" ;;
    *) test -L "$HOME/.ssh/config"
       # OpenSSH resolves ~ from the account database, even with a temporary HOME.
       sed "s|~/.ssh/config.local|$HOME/.ssh/config.local|" "$HOME/.ssh/config" > "$HOME/ssh-test"
       ssh -T -G -F "$HOME/ssh-test" private-box > "$HOME/resolved"
       grep -qx 'hostname preserved.example' "$HOME/resolved" ;;
  esac
  case "$profile" in
    macos|linux) test -L "$HOME/.config/zed/settings.json" ;;
    *) test ! -e "$HOME/.config/zed/settings.json" ;;
  esac
  if [ "$profile" = macos ]; then test -L "$HOME/.warp/themes"; else test ! -e "$HOME/.warp/themes"; fi
done

# Reinstall after switching checkouts, copying a managed config, or moving the checkout.
export HOME="$sandbox/linux"
old="$sandbox/old"
mkdir -p "$old"
cp -R "$DOTFILES_DIR/git" "$DOTFILES_DIR/ssh" "$DOTFILES_DIR/zsh" "$old/"
git config --file "$HOME/.gitconfig.local" user.name 'Local User'
DOTFILES_DIR="$old" link_core linux
link_core linux
test "$(readlink "$HOME/.ssh/config")" = "$DOTFILES_DIR/ssh/config"
test "$(git config --global --includes user.name)" = 'Local User'
grep -q preserved.example "$HOME/.ssh/config.local"
DOTFILES_DIR="$old" link_core linux
mv "$old" "$sandbox/moved"
link_core linux
test ! -L "$HOME/.gitconfig.previous"
rm "$HOME/.gitconfig"
cp "$DOTFILES_DIR/git/gitconfig" "$HOME/.gitconfig"
link_core devcontainer
test "$(git config --global --includes user.name)" = 'Local User'
test ! -e "$HOME/.gitconfig.previous"

# A customized regular config that would include itself must stay active.
rm "$HOME/.gitconfig"
git config --file "$HOME/.gitconfig" include.path "$HOME/.gitconfig.previous"
if (link_core devcontainer); then exit 1; fi
test ! -L "$HOME/.gitconfig"
test ! -e "$HOME/.gitconfig.previous"
git config --global --includes --list >/dev/null

# A foreign SSH link with an existing local config needs manual reconciliation.
rm "$HOME/.ssh/config"
echo 'Host company' > "$sandbox/company-ssh"
ln -s "$sandbox/company-ssh" "$HOME/.ssh/config"
if (link_core linux); then exit 1; fi
test "$(readlink "$HOME/.ssh/config")" = "$sandbox/company-ssh"

# Exercise the updater without a remote or a package manager.
export HOME="$sandbox/update"
mkdir -p "$sandbox/bin"
cat > "$sandbox/bin/git" <<'GIT'
#!/bin/sh
if [ "$1" = config ]; then exec "$real_git" "$@"; fi
case "$3" in
  rev-parse) echo test-commit ;;
  pull) exit "${pull_status:-0}" ;;
  *) exit 99 ;;
esac
GIT
chmod +x "$sandbox/bin/git"
real_git="$(command -v git)"
export real_git PATH="$sandbox/bin:$PATH"
source "$DOTFILES_DIR/scripts/lib.sh"
save_profile vps core
if pull_status=1 "$DOTFILES_DIR/bin/dotfiles-update"; then exit 1; fi
test ! -e "$HOME/.zshrc"
"$DOTFILES_DIR/bin/dotfiles-update"
test -L "$HOME/.ssh/config"
test ! -e "$HOME/.config/zed/settings.json"

export HOME="$sandbox/conflict"
mkdir -p "$HOME/.ssh"
echo existing > "$HOME/.ssh/config"
echo local > "$HOME/.ssh/config.local"
if (link_core linux); then exit 1; fi
grep -qx existing "$HOME/.ssh/config"
grep -qx local "$HOME/.ssh/config.local"
