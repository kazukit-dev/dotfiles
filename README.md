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
    git clone git@github.com:kazukit-dev/dotfiles.git > ~/ghq/github.com/kazukit-dev/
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
- `nix run .#update` - Update flake.lock dependencies
- `nix run .#secrets` - Scan repository for hardcoded secrets using gitleaks

## Rex settings

Apply `UDEV Gothic 35NFLG` at 18pt and the `Kanagawa Dragon` theme defined in `config/rex/themes/Kanagawa Dragon`:

```sh
rex -C gabi do ./config/rex/lua/settings.lua
```

After applying home-manager, the same file is available at `~/.config/rex/lua/settings.lua`:

```sh
rex -C gabi do ~/.config/rex/lua/settings.lua
```

Enable Remote Control in Rex's Settings > General > Client Info before running the script.

`config/rex/.luarc.json` loads local LuaLS types for Rex configuration APIs and the 231 client actions reported by Rex.app 1.0.0. Editing these files in Neovim provides API completion; `rex.client.queue` also checks action names and arguments. Update `config/rex/types/rex.lua` when using actions introduced by a newer Rex version.

Customize commands and shortcuts in `config/rex/init.lua`. For example, add this to split right with Cmd+D:

```lua
rex.bind("cmd+d", "pane.split", { direction = "right" })
```

After `~/.config/rex` is linked by home-manager, validate and reload changes:

```sh
rex config check
rex config reload
```

The `apply_settings` custom command reapplies `lua/settings.lua` and is also available in the command palette as **Apply appearance settings**:

```sh
rex -C gabi do apply_settings
```
