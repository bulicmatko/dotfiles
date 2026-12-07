<p align="center">
  <img src="assets/readme/banner.svg" alt="bulicmatko/dotfiles" width="100%">
</p>

[![CI](https://github.com/bulicmatko/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/bulicmatko/dotfiles/actions/workflows/ci.yml)

Personal dotfiles — the single source of truth for every machine I use:
macOS laptops, Linux boxes, and devcontainers.

Everything is **symlinked** from this repo into place, so editing a setting in
any tool changes the file _in this repo_. Commit and push on one machine,
pull on another — done.

The repo contains **no personal identity**: the installer asks for a git
name/email on first run and stores them in untracked `~/.gitconfig.local`.
Anyone can use these dotfiles as-is.

## Setup

```sh
git clone https://github.com/bulicmatko/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
./install.sh
```

`install.sh` detects the platform (or force one with
`./install.sh macos|linux|devcontainer`), asks before each step (Enter = yes),
and is safe to re-run. Files it would overwrite are kept as
`<name>.backup.<timestamp>`.

On macOS it installs Homebrew and everything in the [Brewfile](Brewfile),
links the zsh, git, ssh, Zed, VSCode, Warp, Claude Code, and GitHub CLI
config, sets up oh-my-zsh with the starship prompt and nvm, creates an
ed25519 SSH key with its passphrase in the Apple keychain (add the printed
public key to [GitHub](https://github.com/settings/keys)), and applies the
system settings in [os/macos/defaults.sh](os/macos/defaults.sh). Linux gets
the same configs and shell via apt; devcontainers get zsh, starship, and git.

Fresh Debian and Ubuntu machines ship without git — install it before cloning
with `sudo apt-get update && sudo apt-get install -y git` (drop `sudo` when
logged in as root).

## Staying in sync

Tweak a setting inside Zed, VSCode, or Warp and the file in this repo
changes — commit and push. Keep the tools' own settings sync off so the repo
stays the source of truth.

On every other machine, run `dotfiles-update` (in `bin/`, which `zshrc` puts
on PATH). It pulls the repo, upgrades Homebrew, installs apps added to the
Brewfile, updates oh-my-zsh, links new configs, installs VSCode extensions,
and re-applies the macOS settings.

Apps removed from the Brewfile are never uninstalled automatically: for each
one still installed, `dotfiles-update` asks `[y/N]` once. Each machine
remembers the commit it last updated from in a local git ref,
`refs/dotfiles/last-update`, which is never pushed.

## Claude Code status line

[statusline.sh](settings/claude/statusline.sh) shows the model, effort,
session cost, and context use, then claude.ai plan usage for the 5-hour and
weekly windows with the time each one resets, and the folder and branch on a
second line. Effort takes the colors of Claude Code's effort picker, and max
shows as a flexing ᕦ(ò_óˇ)ᕤ in a rainbow. Colors turn yellow and red as context
and usage near their limits.

<p align="center">
  <img src="assets/readme/statusline.svg" alt="Claude Code status line under the input box: model, effort, cost, context, 5-hour and weekly usage, then folder and branch" width="100%">
</p>

## Theme

Warp, Zed, and VSCode share the Tokyo Night Storm palette, defined for Warp in
[tokyo_night_storm.yml](settings/warp/themes/tokyo_night_storm.yml).

<p align="center">
  <img src="assets/readme/theme.svg" alt="The Tokyo Night Storm palette: terminal colors plus background, foreground, and accent" width="100%">
</p>

## Devcontainers

VSCode's `"dotfiles.repository": "bulicmatko/dotfiles"` (already in
[settings/vscode/settings.json](settings/vscode/settings.json)) clones this
repo into every container and runs `install.sh`. For the project side, copy
the [node](devcontainer/node/devcontainer.json),
[bun](devcontainer/bun/devcontainer.json), or
[go](devcontainer/go/devcontainer.json) template to
`<project>/.devcontainer/devcontainer.json`.

## Machine-specific overrides

Untracked files, included last so they win over the synced config:

| File                  | Purpose                                                        |
| --------------------- | -------------------------------------------------------------- |
| `~/.gitconfig.local`  | commit identity + git overrides (work email, credential helper) |
| `~/.zshrc.local`      | extra shell config, sourced at the end of `zshrc`              |
| `~/.ssh/config.local` | private SSH hosts (VPS IPs, work jumphosts)                    |

## License

Released under the [MIT License](LICENSE) — use, copy, and adapt freely.

---

<p align="center">
  Built with ❤️ by <a href="https://github.com/bulicmatko">🙋🏻‍♂️ Matko</a>
  and <a href="https://claude.com/claude-code">🤖 Claude</a>
</p>
