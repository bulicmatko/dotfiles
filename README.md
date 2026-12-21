<p align="center">
  <img src="assets/readme/banner.svg" alt="bulicmatko/dotfiles" width="100%">
</p>

[![CI](https://github.com/bulicmatko/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/bulicmatko/dotfiles/actions/workflows/ci.yml)

## Set up your machine

Clone the repo somewhere permanent. The installer links your configuration files to this checkout. On a minimal Debian or Ubuntu system, install Git first with `apt-get update && apt-get install -y git` as root.

```sh
git clone https://github.com/bulicmatko/dotfiles.git ~/Projects/dotfiles
cd ~/Projects/dotfiles
```

| Machine | Command | What setup offers |
| --- | --- | --- |
| Mac | `./install.sh macos` | zsh, Starship, Git and SSH configuration, shell tools, Homebrew packages and apps, editor, Warp and Hammerspoon settings, SSH key with Apple Keychain, macOS preferences and wallpaper. See the [Brewfile](Brewfile) and [system preferences](os/macos/defaults.sh). |
| Debian/Ubuntu workbox | `./install.sh linux` | zsh, Git, curl, keychain and fzf through apt, shell tools, Git and SSH configuration, an SSH key, zsh as the login shell, and optional application settings. |
| Headless Debian/Ubuntu VPS | `./install.sh vps` | The workbox terminal setup, including keychain, fzf, Git, SSH and a zsh login shell. Desktop settings and editor extensions are skipped. |
| Devcontainer or Codespace | `./install.sh devcontainer` | zsh, Oh My Zsh, Starship and Git configuration. The installer adds missing zsh, Git and curl through apt. The project image supplies the language tools. |

On first setup, `./install.sh` detects macOS, Linux or a container. Choose `vps` explicitly for a headless server. VS Code can run setup automatically when it opens a [devcontainer](#devcontainers).

On a Mac or Linux host, **Link terminal configuration** links your zsh, Starship, Git and SSH files. **Install shell tools** installs Oh My Zsh, Starship and nvm. **Link application settings** links Zed, VS Code, Claude Code and GitHub CLI settings, adds Warp and Hammerspoon settings on macOS, and installs extensions when the `code` command is available.

**Without a terminal, setup accepts the defaults**, including macOS preferences on a fresh install. Creating an SSH key requires a terminal. Existing regular configs are backed up beside their destinations. Git settings and SSH hosts remain active through `~/.gitconfig.previous` and `~/.ssh/config.local`. If the corresponding migration destination already exists alongside an unmanaged config, setup asks you to reconcile the files.

## Update or change your setup

- **Sync changes across machines.** Editing a linked file edits the checkout. Commit and push, then run `dotfiles-update` on each other machine. It pulls changes and reapplies your enabled links, extensions, Oh My Zsh plugins, Homebrew packages and macOS preferences. It asks before uninstalling an app removed from the Brewfile.
- **Change your choices.** Run `./install.sh` again. It reads your profile and choices from `~/.config/dotfiles/profile` and offers them as defaults. On an older installation, run setup once to record missing choices. Disabling a group skips future setup for it. Existing links still point to the checkout.
- **Repeat an install-time step.** Use `./install.sh` for apt packages, nvm, SSH key creation, login shell or wallpaper.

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

## Window sizes

[init.lua](settings/hammerspoon/init.lua) gives Hammerspoon a keyboard mode
for window sizes. Press Ctrl+Space, then one key: C centers the focused
window, the other letters resize it to a fixed size around its center, Space
fills the screen, and Cmd with an arrow fills the left, right, top or bottom
half. The mode stays open after a half, so you can press another key. A cheat
sheet shows the keys while the mode is open, and Esc closes it. Edit the sizes
in the file's SETTINGS section; Hammerspoon reloads on save. Moving windows
needs Accessibility access for Hammerspoon under Privacy & Security.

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

| File                  | Purpose                                                        |
| --------------------- | -------------------------------------------------------------- |
| `~/.gitconfig.identity` | fallback commit name and email |
| `~/.gitconfig.local` | explicit Git overrides, including the credential helper |
| `~/.zshrc.local`      | extra shell config, sourced at the end of `zshrc`              |
| `~/.ssh/config.local` | private SSH hosts (VPS IPs, work jumphosts)                    |

## License

Released under the [MIT License](LICENSE) — use, copy, and adapt freely.

---

<p align="center">
  Built with ❤️ by <a href="https://github.com/bulicmatko">🙋🏻‍♂️ Matko</a>
  and <a href="https://claude.com/claude-code">🤖 Claude</a>
</p>
