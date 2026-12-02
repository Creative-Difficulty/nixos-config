# macOS-only part of the Home Manager configuration (standalone Home Manager, no nix-darwin yet)
{
  lib,
  pkgs,
  ...
}:
{
  config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    # Login shell is macOS's /bin/zsh, so HM only writes its dotfiles and installs no zsh
    programs.zsh = {
      enable = true;
      package = null;
      profileExtra = builtins.readFile ../dotfiles/.zprofile;
      initContent = builtins.readFile ../dotfiles/.zshrc;
    };

    programs.ghostty.enableZshIntegration = true;

    home.file = {
      # Without XDG_CONFIG_HOME, lazygit on macOS reads its config from Application Support
      "Library/Application Support/lazygit/config.yml".source = ../dotfiles/.config/lazygit/config.yml;
    }
    // lib.optionalAttrs (builtins.pathExists ../dotfiles/.aerospace.toml) {
      ".aerospace.toml".source = ../dotfiles/.aerospace.toml;
    };
  };
}
