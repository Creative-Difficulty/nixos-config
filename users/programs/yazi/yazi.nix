{
  lib,
  pkgs,
  config,
  ...
}:
{
  # yazi.toml comes through the recursive .config link in users/common.nix
  programs.yazi = {
    enable = true;
    # Set explicitly, Home Manager's default becomes "y" from home.stateVersion 26.05
    shellWrapperName = "yy";
  };

  # `y` runs yazi without cd-on-exit; kept out of programs.yazi.package so extraPackages still applies
  home.packages = [
    (pkgs.writeShellScriptBin "y" ''exec ${lib.getExe config.programs.yazi.finalPackage} "$@"'')
  ];
}
