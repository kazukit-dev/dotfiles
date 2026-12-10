{
  username,
  homedir,
  ...
}:
{
  imports = [
    (import ./homebrew.nix { inherit homedir; })
    ./system.nix
    ./fonts.nix
  ];
  users.users.${username} = {
    home = homedir;
  };
  # GUI apps never read ~/.zshenv. Without these launchd variables, agent
  # integrations and npx fall back to ~/.codex, ~/.claude and ~/.npm.
  launchd.user.envVariables = {
    CODEX_HOME = "${homedir}/.config/codex";
    CLAUDE_CONFIG_DIR = "${homedir}/.config/claude";
    NPM_CONFIG_USERCONFIG = "${homedir}/.config/npm/npmrc";
    NPM_CONFIG_CACHE = "${homedir}/.cache/npm";
  };

  # Disable nix-darwin's compinit; managed by sheldon in .zshrc
  programs.zsh = {
    enable = true;
    enableCompletion = false;
    enableBashCompletion = false;
  };

  # Replaces nix.gc: nh clean also removes old home-manager generations and
  # gcroots such as result symlinks, which nix-collect-garbage leaves alone.
  programs.nh = {
    enable = true;
    clean = {
      enable = true;
      extraArgs = "--keep-since 14d";
    };
  };

  nix = {
    settings = {
      # Not left to the flake's nixConfig alone: that applies only to commands
      # run against this flake and asks for confirmation first.
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      substituters = [
        "https://kazukit.cachix.org"
        "https://nix-community.cachix.org"
        "https://cache.numtide.com"
      ];
      trusted-public-keys = [
        "kazukit.cachix.org-1:pL0zV9aaRVYz0wdxKhfwFXISwTDb10wK7hxbuaxL93Q="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
      always-allow-substitutes = true;
      # Not `true`: llm-agents' claude-code sets __noChroot for macOS's ICU
      # data, so a local build of it would fail under the strict sandbox.
      sandbox = "relaxed";
      flake-registry = "";
      accept-flake-config = false;
    };
    optimise.automatic = true;
  };
}
