#!/usr/bin/env bash
#
# Devcontainer / Codespaces setup: shell, prompt and git only, no prompts.
# SSH comes from agent forwarding; GUI app settings don't apply here.

set -euo pipefail
source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)/scripts/lib.sh"
detect_sudo

missing=()
for cmd in zsh git curl; do
  command -v "$cmd" >/dev/null || missing+=("$cmd")
done
if [ "${#missing[@]}" -gt 0 ]; then
  command -v apt-get >/dev/null || fail "Install missing container tools: ${missing[*]}"
  export DEBIAN_FRONTEND=noninteractive
  $SUDO apt-get update
  $SUDO apt-get install -y "${missing[@]}"
fi

link_core devcontainer
setup_git_identity
setup_shell
set_default_shell_zsh

save_profile devcontainer core shell
ok "devcontainer setup complete"
