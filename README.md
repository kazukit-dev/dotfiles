# dotfiles

Personal dotfiles configuration managed with Nix, nix-darwin, and home-manager.

> [!WARNING]
> On a machine that still runs Determinate Nix, do not run `nix run .#switch` before following [Migrate from Determinate Nix to upstream Nix](docs/migrate-to-upstream-nix.md).
> nix-darwin now manages `/etc/nix/nix.conf`, which conflicts with Determinate's and aborts the activation.

## Overview

This repository provides a declarative and reproducible development environment configuration for macOS using:

- **Nix** - Functional package manager for reproducible builds
- **nix-darwin** - Declarative macOS system configuration
- **home-manager** - User environment and dotfiles management

## Initial setup

1. Install Nix with the [official Nix installer](https://github.com/NixOS/nix-installer):

   ```sh
   curl -sSfL https://channels.nixos.org/nix-latest/nix-installer | sh -s -- install --enable-flakes
   ```

2. Clone this repository:

    ```sh
    mkdir -p ~/ghq/github.com/kazukit-dev
    git clone git@github.com:kazukit-dev/dotfiles.git ~/ghq/github.com/kazukit-dev/dotfiles
    ```

3. Move the installer's Nix configuration aside so that nix-darwin can manage it:

   ```sh
   sudo mv /etc/nix/nix.conf /etc/nix/nix.conf.before-nix-darwin
   ```

4. Apply the nix-darwin configuration:

   ```sh
   sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin -- switch --flake .#<hostname>
   ```

5. Enable 1Password SSH agent:

   Open 1Password > Settings > Developer and enable "Use the SSH agent".
   This allows SSH keys stored in 1Password to be used for Git signing and SSH authentication.

6. Setup git signing key:

   ```sh
   ./scripts/setup-git-signing-key.sh
   git config --file ~/.config/git/config.local user.name "your name"
   git config --file ~/.config/git/config.local user.email "your email"
   ```
## Available Nix Apps

- `nix run .#switch` - Build the nix-darwin and home-manager configuration, show the package diff, and apply it after you confirm (via `nh darwin switch --ask`)
- `nix run .#secrets` - Scan repository for hardcoded secrets using gitleaks

Flake lock updates come from the [Update flake](.github/workflows/update-flake.yml) workflow, which applies a 7-day cooldown. Renovate handles other dependency updates.

## Documentation

- [Migrate from Determinate Nix to upstream Nix](docs/migrate-to-upstream-nix.md)
- [Upgrade Nix on gabi](docs/upgrade-nix.md)

## Rex settings

The [Rex skill from mizchi/skills](https://github.com/mizchi/skills/tree/main/rex)
is pinned by the `mizchi-skills` flake input. agent-skills-nix installs it into
`~/.config/codex/skills/rex` and `~/.config/claude/skills/rex` with `nix run .#switch`,
including its `rex-status`, `rex-pane`, `rex-preview`, and `rex-brief` helpers.
Use Nix to manage this skill instead of Rex's **Install Rex for Agents** command
or `rex skill setup`, which creates `~/.agents/skills/rex` for Codex.

Apply `Moralerspace Neon` at 18pt and the `Kanagawa Dragon` theme defined in `config/rex/themes/Kanagawa Dragon`:

```sh
rex -C gabi do ./config/rex/lua/settings.lua
```

After applying home-manager, the same file is available at `~/.config/rex/lua/settings.lua`:

```sh
rex -C gabi do ~/.config/rex/lua/settings.lua
```

Enable Remote Control in Rex's Settings > General > Client Info before running the script.

`config/rex/.luarc.json` loads local LuaLS types for Rex configuration APIs and the 231 client actions reported by Rex.app 1.0.0. Editing these files in Neovim provides API completion; `rex.client.queue` also checks action names and arguments. Update `config/rex/types/rex.lua` when using actions introduced by a newer Rex version.

Customize commands in `config/rex/init.lua` and shortcuts in `config/rex/lua/keys.lua`. Rex's own Cmd shortcuts cover most actions, such as `Cmd+D` to split. These are added on top:

| Key | Action |
| --- | --- |
| `Cmd+Shift+H` / `J` / `K` / `L` | Focus left / down / up / right |
| `Cmd+P` | Go to Anything (`pane.go_to`, needs the New Quick Switcher setting from `lua/settings.lua`) |
| `Cmd+U` | Focus the pane waiting on you, failed, or finished |
| `Cmd+O` / `Cmd+I` | Navigate back / forward through the panes you visited |
| `Cmd+Shift+E` | Apply dev layout here (`dev_layout_here`) |

Actions with no Rex shortcut use the `Ctrl+Q` prefix; press the prefix and then one of these keys:

| Key | Action |
| --- | --- |
| `Shift+J` / `Shift+K` | Next / previous session |
| `Shift+W` / `Shift+P` | Rename session / pane |
| `Shift+R` | Reload config |
| `g` | Pick a ghq repository and switch to its session, creating it if needed (`ghq_session`) |
| `r` | Resize mode: `h` / `j` / `k` / `l` or arrow keys; exit with Escape or Enter |
| `Ctrl+Q` | Send Ctrl+Q to the terminal |

**Open dev layout** in the command palette (`dev_layout`) opens a tab with nvim, a shell below it, and claude on the right, in the focused pane's directory. **Apply dev layout here** (`dev_layout_here`) splits the focused pane into the same layout instead. Herdr's team script bound to `Shift+T` is not ported.

After `~/.config/rex` is linked by home-manager, validate and reload changes:

```sh
rex config check
rex config reload
```

The `apply_settings` custom command reapplies `lua/settings.lua` and is also available in the command palette as **Apply appearance settings**:

```sh
rex -C gabi do apply_settings
```
