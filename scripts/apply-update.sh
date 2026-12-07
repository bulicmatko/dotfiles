#!/usr/bin/env bash
# Apply the checkout fetched by bin/dotfiles-update.
set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/scripts/lib.sh"
repo() { git -C "$DOTFILES_DIR" "$@"; }
last="$1"
[ -f "$profile_file" ] || fail "Run ./install.sh once to select this machine’s update settings"
IFS= read -r profile < "$profile_file" || fail "Could not read the profile from $profile_file"
case "$profile" in macos|linux|vps|devcontainer) ;; *) fail "Unknown profile in $profile_file" ;; esac
enabled() { grep -Fxq "$1" "$profile_file"; }

# brewfile_entries — "brew name" / "cask name" lines from a Brewfile on stdin.
brewfile_entries() {
  awk '/^(brew|cask) "/ { match($0, /"[^"]+"/); print $1, substr($0, RSTART + 1, RLENGTH - 2) }' | sort
}

if [ "$profile" = macos ] && enabled brew; then
  info "updating Homebrew apps"
  brew update
  brew upgrade
  trust_brew_taps
  brew bundle --file="$DOTFILES_DIR/Brewfile" --no-upgrade || fail "brew bundle reported issues"

  # Apps removed from the Brewfile since the last update are never removed
  # automatically: each one still installed here gets a question. The list
  # comes in on fd 3 so the question can read the terminal on stdin.
  removed="$(comm -23 \
    <(repo show "$last:Brewfile" 2>/dev/null | brewfile_entries) \
    <(brewfile_entries < "$DOTFILES_DIR/Brewfile"))"
  while read -r kind name <&3; do
    [ -n "$name" ] || continue
    [ "$kind" = "cask" ] && flag=--cask || flag=--formula
    brew list "$flag" "$name" >/dev/null 2>&1 || continue
    if confirm "$name was removed from the Brewfile — uninstall it here?" no; then
      brew uninstall "$flag" "$name" || fail "could not uninstall $name"
    else
      ok "kept $name"
    fi
  done 3<<EOF
$removed
EOF

fi

if enabled shell; then
  info "updating oh-my-zsh and plugins"
  for dir in "$HOME/.oh-my-zsh" "$HOME/.oh-my-zsh/custom/plugins"/*; do
    [ -d "$dir/.git" ] || continue
    git -C "$dir" pull --ff-only --quiet || fail "could not update ${dir##*/}"
  done
fi

if enabled core; then link_core "$profile"; fi
if enabled apps; then
  link_apps "$profile"
  install_vscode_extensions
fi

if [ "$profile" = macos ] && enabled defaults; then
  info "applying macOS settings (Dock and Finder restart)"
  bash "$DOTFILES_DIR/os/macos/defaults.sh" || fail "macOS settings reported issues"
fi

if enabled brew; then repo update-ref refs/dotfiles/last-update HEAD; fi
ok "everything up to date"
