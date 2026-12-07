#!/usr/bin/env bash
# Run the actual entry point with host changes confined to a disposable home.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox/home" PATH="$sandbox/bin:$PATH" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME/.oh-my-zsh/custom/plugins" "$HOME/.nvm" "$sandbox/bin"
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  mkdir -p "$HOME/.oh-my-zsh/custom/plugins/$plugin/.git"
done
echo '# stub' > "$HOME/.nvm/nvm.sh"
for cmd in apt-get sudo chsh zsh starship code; do
  # shellcheck disable=SC2016 # HOME is resolved when the stub runs.
  printf '#!/bin/sh\necho %s >> "$HOME/calls"\n' "$cmd" > "$sandbox/bin/$cmd"
done
printf '#!/bin/sh\nexit 99\n' > "$sandbox/bin/curl"
# Exercise the Linux dispatch on a developer Mac as well as Ubuntu CI.
printf '#!/bin/sh\necho Linux\n' > "$sandbox/bin/uname"
chmod +x "$sandbox/bin/"*
git init -q "$HOME/work/project"
git config --file "$HOME/.gitconfig" 'includeIf.gitdir:~/work/.path' work.gitconfig
git config --file "$HOME/work.gitconfig" user.signingkey work-key
git config --file "$HOME/.gitconfig" credential.helper custom-helper
"$repo/install.sh" vps < /dev/null
test "$(git -C "$HOME/work/project" config user.signingkey)" = work-key
test "$(git -C "$HOME" config --get-all credential.helper)" = custom-helper
test -L "$HOME/.zshrc"
test ! -e "$HOME/.config/zed"
profile="$HOME/.config/dotfiles/profile"
grep -Fxq vps "$profile"
grep -Fxq shell "$profile"
if grep -Fxq apps "$profile"; then exit 1; fi

# A rerun without arguments retains the profile and declined setup choices.
printf 'vps\ncore\n' > "$profile"
: > "$HOME/calls"
"$repo/install.sh" < /dev/null
test ! -s "$HOME/calls"
test "$(cat "$profile")" = "$(printf 'vps\ncore')"

# A migration conflict must leave the active Git config in place.
export HOME="$sandbox/conflict"
mkdir -p "$HOME/.ssh"
touch "$HOME/.ssh/config" "$HOME/.ssh/config.local"
git config --file "$HOME/.gitconfig" alias.status-short 'status -sb'
source "$repo/scripts/lib.sh"
if (link_core linux); then exit 1; fi
test "$(git -C / config --global alias.status-short)" = 'status -sb'
test ! -e "$HOME/.gitconfig.previous"

# Prompt for both missing fallback values, even when launched inside a work repo.
git init -q "$HOME/work/project"
git config --file "$HOME/.gitconfig" 'includeIf.gitdir:~/work/.path' work.gitconfig
git config --file "$HOME/work.gitconfig" user.email work@example.com
ask() {
  case "$1" in Name*) echo 'Personal Name' ;; Email*) echo personal@example.com ;; *) exit 1 ;; esac
}
link_core devcontainer
(cd "$HOME/work/project" && setup_git_identity)
test "$(git -C / config user.name)" = 'Personal Name'
test "$(git -C / config user.email)" = personal@example.com
test "$(git -C "$HOME/work/project" config user.email)" = work@example.com
