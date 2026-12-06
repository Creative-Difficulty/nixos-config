{
  programs.direnv = {
    enable = true;
    enableBashIntegration = true;
    # Only takes effect where programs.zsh is enabled (darwin)
    enableZshIntegration = true;
    nix-direnv.enable = true;
  };
}
