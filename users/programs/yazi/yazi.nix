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

  # `y` starts yazi without changing the shell's directory on exit.
  # Separate from programs.yazi.package: Home Manager applies programs.yazi.extraPackages through the
  # package's .override, which a custom package wouldn't have.
  home.packages = [
    (pkgs.writeShellScriptBin "y" ''exec ${lib.getExe config.programs.yazi.finalPackage} "$@"'')
  ];
}
