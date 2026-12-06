{ lib, pkgs, ... }:
{
  # yazi.toml comes through the recursive .config link in users/common.nix
  programs.yazi = {
    enable = true;
    # Set explicitly, Home Manager's default becomes "y" from home.stateVersion 26.05
    shellWrapperName = "yy";
    # `y` starts yazi without changing the shell's directory on exit
    package = pkgs.symlinkJoin {
      inherit (pkgs.yazi) name meta;
      paths = [
        pkgs.yazi
        (pkgs.writeShellScriptBin "y" ''exec ${lib.getExe pkgs.yazi} "$@"'')
      ];
    };
  };
}
