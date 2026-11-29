{
  description = "kazukit's Nix configuration";

  nixConfig = {
    extra-substituters = [
      "https://kazukit.cachix.org"
      "https://nix-community.cachix.org"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "kazukit.cachix.org-1:pL0zV9aaRVYz0wdxKhfwFXISwTDb10wK7hxbuaxL93Q="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    # Not nixos-unstable from GitHub: that would lock revisions with no cooldown.
    # Determinate's nixpkgs-weekly only ships revisions public for 7+ days.
    nixpkgs.url = "https://flakehub.com/f/DeterminateSystems/nixpkgs-weekly/0.1";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks-nix = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      # Do NOT follow our nixpkgs: llm-agents publishes binaries built against
      # its own pinned nixpkgs to cache.numtide.com, so we consume its
      # packages.<system> output directly (not overlays.shared-nixpkgs, which
      # rebuilds against our nixpkgs). Making it follow ours means that once
      # our nixpkgs revision drifts from theirs the derivation hashes diverge
      # and miss the cache, forcing CI to rebuild from source (e.g.
      # agent-browser's pnpm deps OOM the macOS runner).
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Left unpinned on purpose: nix-homebrew#131 is worked around in
    # nix/darwin/homebrew.nix (autoUpdate = false) instead of pinning an old brew.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    flake-parts.url = "github:hercules-ci/flake-parts";
    agent-skills = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ast-grep-skills = {
      url = "github:ast-grep/agent-skill";
      flake = false;
    };
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    context7-skills = {
      url = "github:upstash/context7";
      flake = false;
    };
    agent-browser-skills = {
      url = "github:vercel-labs/agent-browser";
      flake = false;
    };
    mizchi-skills = {
      url = "github:mizchi/skills";
      flake = false;
    };
    natural-japanese-skills = {
      url = "github:coji/natural-japanese";
      flake = false;
    };
    herdr-skills = {
      url = "github:herdrdev/herdr";
      flake = false;
    };
    vercel-skills = {
      url = "github:vercel-labs/agent-skills";
      flake = false;
    };
  };

  outputs =
    inputs@{
      flake-parts,
      treefmt-nix,
      git-hooks-nix,
      ...
    }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      debug = true;

      imports = [
        treefmt-nix.flakeModule
        git-hooks-nix.flakeModule
      ];

      # aarch64-linux is needed for CI (GitHub Actions ARM runner).
      # perSystem outputs like treefmt formatter are system-dependent,
      # so the runner's architecture must be listed here.
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
      ];

      perSystem =
        { config, pkgs, ... }:
        {
          treefmt = {
            projectRootFile = "flake.nix";
            programs = {
              # Nix
              nixfmt.enable = true;
              # Lua
              stylua.enable = true;
              # Shell
              shfmt.enable = true;
              # Toml
              taplo.enable = true;
              # Yaml
              yamlfmt.enable = true;
              # JavaScript
              oxfmt = {
                enable = true;
                includes = [
                  "*.js"
                  "*.ts"
                  "*.json"
                  "*.jsonc"
                ];
              };
            };
          };

          pre-commit.settings.hooks = {
            treefmt = {
              enable = true;
              verbose = true;
              packageOverrides.treefmt = config.treefmt.build.wrapper;
            };
            deadnix = {
              enable = true;
              verbose = true;
            };
            statix = {
              enable = true;
              verbose = true;
            };
            gitleaks = {
              enable = true;
              verbose = true;
            };
          };

          devShells.default = pkgs.mkShell {
            inherit (config.pre-commit) shellHook;
            packages = config.pre-commit.settings.enabledPackages;
          };

          apps = {
            switch = {
              type = "app";
              meta.description = "Build, show the package diff with nvd, then apply the nix-darwin configuration";
              program = toString (
                pkgs.writeShellScript "switch" ''
                  set -euo pipefail
                  system=$(nix build --no-link --print-out-paths ".#darwinConfigurations.gabi.system")
                  ${pkgs.nvd}/bin/nvd diff /run/current-system "$system"

                  # Keep the prompt: with a cached sudo credential, the switch
                  # would start before the diff above has been read.
                  if ! read -r -p "Apply? [y/N] " answer </dev/tty; then
                    answer=""
                  fi
                  case "$answer" in
                    y | Y) ;;
                    *)
                      echo "Not applied."
                      exit 0
                      ;;
                  esac

                  # Not `nix run nix-darwin`: that resolves nix-darwin through the
                  # flake registry instead of the revision pinned in flake.lock.
                  sudo "$system/sw/bin/darwin-rebuild" switch --flake ".#gabi"
                  echo "Done!"
                ''
              );
            };
            update = {
              type = "app";
              meta.description = "Update flake.lock dependencies";
              program = toString (
                pkgs.writeShellScript "update" ''
                  set -e
                  echo "Updating flake.lock..."
                  nix flake update
                  echo "Done!"
                ''
              );
            };
            lgtm = {
              type = "app";
              meta.description = "Start the local Grafana OTel LGTM stack (args are passed to docker compose)";
              program = toString (
                pkgs.writeShellScript "lgtm" ''
                  set -e
                  colima status >/dev/null 2>&1 || colima start
                  if [ "$#" -eq 0 ]; then
                    set -- up -d
                  fi
                  docker compose -f ${./config/otel-lgtm/compose.yaml} "$@"
                  if [ "$1" = "up" ]; then
                    echo "Grafana: http://localhost:3000 (admin / admin)"
                  fi
                ''
              );
            };
            secrets = {
              type = "app";
              meta.description = "Run gitleaks on entire repository";
              program = toString (
                pkgs.writeShellScript "secrets" ''
                  set -e
                  echo "Running gitleaks on entire repository..."
                  ${pkgs.gitleaks}/bin/gitleaks git --verbose --redact
                  echo "Done!"
                ''
              );
            };
          };

        };

      flake = {
        darwinConfigurations.gabi =
          let
            system = "aarch64-darwin";
            username = "kazuki";
            homedir = "/Users/${username}";
            dotfilesPath = "${homedir}/ghq/github.com/kazukit-dev/dotfiles";
          in
          inputs.nix-darwin.lib.darwinSystem {
            inherit system;
            modules = [
              inputs.nix-homebrew.darwinModules.nix-homebrew
              {
                nix-homebrew = {
                  enable = true;
                  user = username;
                  autoMigrate = true;
                };
              }
              (import ./nix/darwin { inherit username homedir; })
              inputs.home-manager.darwinModules.home-manager
              {
                nixpkgs.config.allowUnfree = true;
                home-manager = {
                  useGlobalPkgs = true;
                  useUserPackages = true;
                  users.${username} = import ./nix/home;
                  extraSpecialArgs = {
                    inherit
                      username
                      homedir
                      dotfilesPath
                      inputs
                      ;
                  };
                };
              }
            ];
          };
      };
    };
}
