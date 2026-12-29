{ lib, pkgs, ... }:
{
  # config/git is linked out of the store, so the gh store path is written here and included from config/git/config.
  xdg.configFile."git-nix/credential".text = ''
    [credential]
    	helper =
    	helper = !${lib.getExe pkgs.gh} auth git-credential
  '';
}
