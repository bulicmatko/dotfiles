#!/usr/bin/env bash
#
# Devcontainer / Codespaces setup: shell, prompt and git only, no prompts.
# SSH comes from agent forwarding; GUI app settings don't apply here.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/lib.sh"
detect_sudo

if ! command -v zsh >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  $SUDO apt-get update
  $SUDO apt-get install -y zsh git curl
fi

setup_git_identity
link_all devcontainer
setup_shell
set_default_shell_zsh

ok "devcontainer setup complete"
