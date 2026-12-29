{
  inputs,
  lib,
  config,
  ...
}:
{
  home = {
    stateVersion = "25.11";
    # programs.codex は、これが true のときだけ CODEX_HOME（~/.config/codex）に書き込む
    preferXdgDirectories = true;
  };
  imports = [
    inputs.nix-index-database.homeModules.nix-index
    inputs.agent-skills.homeManagerModules.default
    ./dotfiles.nix
    ./git.nix
    ./packages.nix
    ./agent-skills.nix
    ./codex.nix
  ];

  programs = {
    # nix-index-database: weekly updated package search database
    nix-index-database.comma.enable = true;

    # direnv: automatically load/unload dev environments
    direnv = {
      enable = true;
      nix-direnv.enable = true;
      silent = true;
    };
  };

  home.activation.createDirectories = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p \
      "${config.home.homeDirectory}/Pictures/Screenshots" \
      "${config.home.homeDirectory}/ghq" \
      "${config.home.homeDirectory}/tmp"
  '';

}
