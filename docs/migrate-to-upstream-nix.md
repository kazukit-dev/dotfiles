# Migrate from Determinate Nix to upstream Nix

This guide moves a machine that was set up with Determinate Nix to upstream Nix ([NixOS/nix](https://github.com/NixOS/nix)), installed with the [official Nix installer](https://github.com/NixOS/nix-installer) and managed by nix-darwin.

> [!WARNING]
> Do not run `nix run .#switch` on a machine that still runs Determinate Nix.
> This configuration lets nix-darwin manage `/etc/nix/nix.conf` (`nix.enable = true`), which conflicts with Determinate's and aborts the activation.
> Follow the steps below instead.

## Before you start

- Claude Code, herdr, Homebrew, and the zsh configuration all live in `/nix/store` and stop working midway through. Quit Claude and work in Terminal.app.
- The 1Password SSH agent and git commit signing may not work until the switch in step 5 finishes.
- Write down the commit to roll back to, before you check out the migration:

  ```sh
  git -C ~/ghq/github.com/kazukit-dev/dotfiles rev-parse HEAD
  ```

- Check out this branch (or `main` after the migration PR is merged) in `~/ghq/github.com/kazukit-dev/dotfiles`.

## Steps

Run all commands from `~/ghq/github.com/kazukit-dev/dotfiles`.

1. Uninstall nix-darwin ([nix-darwin: Uninstalling](https://github.com/nix-darwin/nix-darwin#uninstalling)):

   ```sh
   sudo nix --extra-experimental-features "nix-command flakes" run github:nix-darwin/nix-darwin#darwin-uninstaller
   ```

   Uninstall nix-darwin before Nix. The uninstaller needs Nix and the network, and removing Nix first breaks both (see [Recovery](#recovery)).

2. Uninstall Determinate Nix and reboot:

   ```sh
   sudo /nix/nix-installer uninstall
   sudo reboot
   ```

   After the reboot, check that nothing is left. Each command should print nothing or report that the file does not exist:

   ```sh
   ls /nix /usr/local/bin/determinate-nixd /etc/nix
   diskutil list | grep -i nix
   sudo launchctl list | grep -i -e nix -e determinate
   grep -i nix /etc/synthetic.conf /etc/fstab
   ```

3. Install upstream Nix with the official installer:

   ```sh
   curl -sSfL https://channels.nixos.org/nix-latest/nix-installer | sh -s -- install --enable-flakes
   ```

   Open a new terminal afterwards so that `nix` is on `PATH`.

4. Move the installer's Nix configuration aside so that nix-darwin can manage it:

   ```sh
   sudo mv /etc/nix/nix.conf /etc/nix/nix.conf.before-nix-darwin
   ```

   If `/etc/nix/nix.custom.conf` exists, nix-darwin moves it aside by itself when its content is known, and otherwise stops and prints the `mv` command to run.

5. Apply the nix-darwin configuration:

   ```sh
   sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin -- switch --flake .#gabi
   ```

   The flags are needed because the installer enabled flakes in `/etc/nix/nix.conf`, which step 4 moved aside.
   If the activation stops with "Unexpected files in /etc", check that nothing critical is in the listed files, rename them by adding `.before-nix-darwin`, and run the switch again.

6. Verify the result:

   ```sh
   nix --version                                     # upstream Nix, not "Determinate Nix"
   nix config show | grep -e experimental-features -e substituters -e always-allow-substitutes
   ls -l /nix/var/nix/daemon-socket/socket
   sudo launchctl print system/org.nixos.nix-daemon | head
   sudo launchctl list | grep -e nix-gc -e nix-optimise
   nix registry list | head
   brew --version
   ssh-add -l                                        # 1Password SSH agent
   git commit-tree -S -m test "HEAD^{tree}"           # git signing; prints a dangling commit ID
   ```

   Then start Claude Code and check that `nix` works from its sandbox, for example by running `nix store info` through its Bash tool.

7. Clean up:
   - Remove `/private/var/run/nix-daemon.socket` (the Determinate daemon socket) from `sandbox.network.allowUnixSockets` in `config/claude/settings.json`, and run `nix run .#switch`.
   - Look through `/etc/**/*.before-nix-darwin` and delete the files you no longer need.

## Roll back to Determinate Nix

1. Uninstall nix-darwin, then upstream Nix, and reboot:

   ```sh
   sudo nix --extra-experimental-features "nix-command flakes" run github:nix-darwin/nix-darwin#darwin-uninstaller
   sudo /nix/nix-installer uninstall
   sudo reboot
   ```

2. Install Determinate Nix:

   ```sh
   curl -fsSL https://install.determinate.systems/nix | sh -s -- install
   ```

3. Check out the commit you wrote down and apply it:

   ```sh
   git checkout <commit before the migration>
   sudo nix run github:nix-darwin/nix-darwin -- switch --flake .#gabi
   ```

## Recovery

### Nix was removed while nix-darwin was still installed

nix-darwin's `org.nixos.activate-system` service stays behind and turns `/etc/ssl/certs/ca-certificates.crt` into a broken symlink, so network requests from the new Nix fail with "Problem with the SSL CA cert".
The nix-darwin uninstaller no longer works at this point. Remove the service and the symlink by hand, then install Nix again ([nix-installer quirks](https://github.com/NixOS/nix-installer/blob/main/docs/quirks.md)):

```sh
sudo rm /Library/LaunchDaemons/org.nixos.activate-system.plist
sudo launchctl bootout system/org.nixos.activate-system
/nix/nix-installer uninstall
sudo rm /etc/ssl/certs/ca-certificates.crt
```

### The Nix Store volume is still there after the uninstall

If `diskutil list` still shows a `Nix Store` volume after the reboot, delete it and remove any `nix` lines from `/etc/synthetic.conf` and `/etc/fstab` (edit `/etc/fstab` with `sudo vifs`), then reboot again:

```sh
sudo diskutil apfs deleteVolume "Nix Store"
```
