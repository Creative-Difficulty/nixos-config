{ pkgs, ... }:
{
  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    # Only takes effect where programs.zsh is enabled (darwin)
    enableZshIntegration = true;
    # dotfiles/common/.config/direnv/direnvrc sources nix-direnv from the profile itself
    nix-direnv.enable = false;
  };

  home.packages = [ pkgs.nix-direnv ];
}
