# Upgrade Nix on gabi

This guide upgrades the Nix package manager and daemon on `gabi` (`aarch64-darwin`). Updating flake inputs is a separate step: see the [Update flake](../.github/workflows/update-flake.yml) workflow.

> [!WARNING]
> On a machine that still runs Determinate Nix, follow [Migrate from Determinate Nix to upstream Nix](migrate-to-upstream-nix.md) first.

## How Nix is installed here

Nix was installed with the [official Nix installer](https://github.com/NixOS/nix-installer). After the first `nix-darwin` switch, this configuration leaves [`nix.enable`](https://nix-darwin.github.io/nix-darwin/manual/index.html) at its default of `true`, so nix-darwin manages:

- the Nix package ([`nix.package`](https://nix-darwin.github.io/nix-darwin/manual/index.html), default `pkgs.nix`)
- the `org.nixos.nix-daemon` launchd daemon
- `/etc/nix/nix.conf`

After that switch, nix-darwin chooses the Nix version ([nix-darwin README](https://github.com/nix-darwin/nix-darwin)). `pkgs.nix` is [`nixVersions.stable`](https://github.com/NixOS/nixpkgs/blob/master/pkgs/tools/package-management/nix/README.md) from this flake's nixpkgs. In the current lock that package is Nix 2.35.6; `nixVersions.latest` is Nix 2.36.1, which matches the newest upstream 2.36.x release. Confirm those versions in the current lock before you change anything.

Upgrade Nix by changing the package nix-darwin installs and running `nix run .#switch`. The imperative commands in the [Nix manual](https://nix.dev/manual/nix/2.36/installation/upgrading.html) (`sudo nix-env --install … --attr nix`) and [`sudo -i nix upgrade-nix`](https://github.com/NixOS/nix-installer#upgrading-nix) apply to an unmanaged install. The next `nix run .#switch` puts `nix.package` back.

## Check the current version

```sh
nix --version                 # client; should print "nix (Nix) …", not Determinate
nix store info                # daemon: prints "Version: …"
command -v nix                # after nix-darwin, typically /run/current-system/sw/bin/nix
nix config show experimental-features
```

[`nix store info`](https://nix.dev/manual/nix/2.36/command-ref/new-cli/nix3-store-info) reports the daemon version. [`nix config show`](https://nix.dev/manual/nix/2.36/command-ref/new-cli/nix3-config-show) prints the active configuration.

From `~/ghq/github.com/kazukit-dev/dotfiles`, print the version this flake would install:

```sh
nix eval --raw .#darwinConfigurations.gabi.config.nix.package.version
nix eval --raw .#darwinConfigurations.gabi.pkgs.nixVersions.stable.version
nix eval --raw .#darwinConfigurations.gabi.pkgs.nixVersions.latest.version
```

## Upgrade

1. Write down the current generation so you can roll back:

   ```sh
   darwin-rebuild --list-generations
   ```

2. Choose the Nix package in `nix/darwin/default.nix`.

   That module currently takes `{ username, homedir, ... }`. Add `pkgs` to the argument set so the package expression can use it:

   ```nix
   {
     username,
     homedir,
     pkgs,
     ...
   }:
   ```

   To follow nixpkgs stable (`pkgs.nix`, the default), leave `package` unset. A newer stable release then arrives when the flake lock updates nixpkgs and you switch.

   To install the newest series packaged in this nixpkgs, add `package` inside the existing `nix = { … }` block:

   ```nix
   nix = {
     package = pkgs.nixVersions.latest;
     # existing settings and optimise.automatic stay here
   };
   ```

   To pin one series:

   ```nix
   nix = {
     package = pkgs.nixVersions.nix_2_36;
     # existing settings and optimise.automatic stay here
   };
   ```

   The same setting can also be written at the top level of the module as `nix.package = pkgs.nixVersions.latest;`. Writing `nix.package` inside the `nix` block sets `nix.nix.package` and does not evaluate.

3. Apply the configuration:

   ```sh
   nix run .#switch
   ```

   nix-darwin reloads `org.nixos.nix-daemon` when the launchd plist changes, which it does when `nix.package` changes. If `nix store info` still reports the old daemon version, restart it:

   ```sh
   sudo launchctl kickstart -k system/org.nixos.nix-daemon
   ```

   That restart command is the one documented on nix-darwin's [`services.nix-daemon.logFile`](https://nix-darwin.github.io/nix-darwin/manual/index.html) option.

## Verify

Open a new terminal, then:

```sh
nix --version
nix store info
command -v nix
nix config show experimental-features
sudo launchctl print system/org.nixos.nix-daemon | head
```

The client version and the daemon `Version:` line should match the package you selected.

## Roll back

The durable way to undo a Nix upgrade is to revert the configuration and apply it again. Revert the `package` change, and revert `flake.lock` if that update is what brought in the new `pkgs.nix`, then run `nix run .#switch`. `git revert` of those commits is enough.

A generation rollback switches the running system back immediately:

```sh
sudo darwin-rebuild --rollback
```

To activate a specific generation `N` from `--list-generations`:

```sh
sudo darwin-rebuild --switch-generation N
```

`darwin-rebuild --help` lists these flags ([darwin-rebuild.sh](https://github.com/nix-darwin/nix-darwin/blob/master/pkgs/nix-tools/darwin-rebuild.sh)). `nh darwin`, which `nix run .#switch` uses, does not replace rollback.

A generation rollback restores the previous system generation as a whole: Nix, `/etc`, launchd services, and the rest of that generation. It leaves `nix/darwin/default.nix` and `flake.lock` on the newer revision. The next `nix run .#switch` therefore installs the new Nix again unless you also revert the configuration.

A newer Nix can change the store database schema. If an older Nix then fails with a schema error, dump and reload the database as described in [nix.dev troubleshooting](https://nix.dev/guides/troubleshooting.html). The [Nix upgrade notes](https://nix.dev/manual/nix/2.36/installation/upgrading.html) warn about the same schema change.

## Gotchas

- **`nix run .#switch` owns the installed Nix.** After a switch, `nix` on `PATH` and the daemon both come from `nix.package`. An imperative upgrade is temporary.
- **macOS updates can replace nix-darwin's zsh files.** This configuration sets `programs.zsh.enable = true`, so nix-darwin manages `/etc/zshenv`, `/etc/zprofile`, and `/etc/zshrc` ([zsh module](https://github.com/nix-darwin/nix-darwin/blob/master/modules/programs/zsh/default.nix)). Nix is on `PATH` because `/etc/zshenv` sources `set-environment`, which includes `/run/current-system/sw/bin` ([environment module](https://github.com/nix-darwin/nix-darwin/blob/master/modules/environment/default.nix)). The [nix.dev `/etc/zshrc` hook](https://nix.dev/guides/troubleshooting.html) is for an unmanaged install. Appending it here changes a file nix-darwin owns.

  If `nix` disappears after a macOS update, restore `PATH` for the current shell only and re-apply the configuration. Do not edit `/etc` by hand. `nix run .#switch` starts that one `nix` binary, then the app runs `nh darwin switch`, and `nh` looks up `nix` on `PATH` ([nh darwin.rs](https://github.com/nix-community/nh/blob/master/crates/nh-darwin/src/darwin.rs)):

  ```sh
  cd ~/ghq/github.com/kazukit-dev/dotfiles
  export PATH="/run/current-system/sw/bin:$PATH"
  nix run .#switch
  ```

  If activation stops with `Unexpected files in /etc`, inspect each listed file, move it aside, and run the same three commands again ([etc checks](https://github.com/nix-darwin/nix-darwin/blob/master/modules/system/etc.nix)):

  ```sh
  sudo mv /etc/zshrc /etc/zshrc.before-nix-darwin
  ```

- **Old generations are garbage-collected.** `programs.nh.clean` keeps generations from the last 14 days. Roll back before that window closes if you need the previous Nix.
