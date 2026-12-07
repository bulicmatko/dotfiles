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

# Exercise the updater without a remote or a package manager.
export HOME="$sandbox/update"
mkdir -p "$sandbox/bin"
cat > "$sandbox/bin/git" <<'GIT'
#!/bin/sh
case "$3" in
  rev-parse) echo test-commit ;;
  pull) exit "${pull_status:-0}" ;;
  *) exit 99 ;;
esac
GIT
chmod +x "$sandbox/bin/git"
export PATH="$sandbox/bin:$PATH"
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
