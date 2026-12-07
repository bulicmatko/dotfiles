#!/usr/bin/env bash
#
# Single entrypoint. Detects where it is running and dispatches to the right
# installer in os/. Safe to re-run at any time — every step is idempotent.
#
#   ./install.sh              auto-detect (macOS / Linux / devcontainer)
#   ./install.sh macos        force a specific installer
#   ./install.sh linux
#   ./install.sh vps          headless Debian/Ubuntu
#   ./install.sh devcontainer
#
# GitHub Codespaces and the VSCode Dev Containers extension run this file
# automatically when this repo is configured as your dotfiles repository.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$DOTFILES_DIR/scripts/lib.sh"

if [ "$#" -gt 0 ]; then
  TARGET="$1"
elif [ -f "$profile_file" ]; then
  IFS= read -r TARGET < "$profile_file" || fail "Could not read the profile from $profile_file"
else
  TARGET="$(detect_target)"
fi

case "$TARGET" in
  vps) exec bash "$DOTFILES_DIR/os/linux/install.sh" vps ;;
  macos|linux|devcontainer)
    exec bash "$DOTFILES_DIR/os/$TARGET/install.sh"
    ;;
  *)
    echo "Unsupported platform: $TARGET (expected macos, linux, vps, or devcontainer)" >&2
    exit 1
    ;;
esac
