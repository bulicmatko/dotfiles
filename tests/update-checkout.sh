#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME/.config/dotfiles"
printf 'devcontainer\ncore\n' > "$HOME/.config/dotfiles/profile"
upstream="$sandbox/upstream"
git init -q "$upstream"
cp -R "$repo/scripts" "$repo/bin" "$repo/git" "$repo/zsh" "$repo/settings" "$upstream/"
git -C "$upstream" add .
git -C "$upstream" -c user.name=test -c user.email=test@example.com commit -qm initial
git clone -q "$upstream" "$sandbox/checkout"
# Introduce a config link in the incoming revision.
cat >> "$upstream/scripts/lib.sh" <<'LIB'
link_core() {
  link_file zsh/zshrc "$HOME/.new-link"
}
LIB
git -C "$upstream" -c user.name=test -c user.email=test@example.com commit -qam 'add link'
"$sandbox/checkout/bin/dotfiles-update"
test -f "$HOME/.new-link"

# First Brew update pulls a removal, fails to apply, then retries from the same baseline.
echo 'brew "old-tool"' > "$upstream/Brewfile"
git -C "$upstream" add Brewfile
git -C "$upstream" -c user.name=test -c user.email=test@example.com commit -qm 'install old tool'
git clone -q "$upstream" "$sandbox/mac"
baseline="$(git -C "$sandbox/mac" rev-parse HEAD)"
: > "$upstream/Brewfile"
git -C "$upstream" -c user.name=test -c user.email=test@example.com commit -qam 'remove old tool'
printf 'macos\nbrew\n' > "$HOME/.config/dotfiles/profile"
mkdir -p "$sandbox/bin"
cat > "$sandbox/bin/brew" <<'BREW'
#!/bin/sh
if [ "$1" = bundle ]; then exit "${bundle_status:-0}"; fi
BREW
chmod +x "$sandbox/bin/brew"
export PATH="$sandbox/bin:$PATH"
if bundle_status=1 "$sandbox/mac/bin/dotfiles-update"; then exit 1; fi
test "$(git -C "$sandbox/mac" rev-parse refs/dotfiles/last-update)" = "$baseline"
"$sandbox/mac/bin/dotfiles-update" </dev/null > "$sandbox/retry.log"
grep -q 'kept old-tool' "$sandbox/retry.log"
test "$(git -C "$sandbox/mac" rev-parse refs/dotfiles/last-update)" = "$(git -C "$sandbox/mac" rev-parse HEAD)"
