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
      initContent = builtins.readFile ../dotfiles/darwin/.zshrc;
    };

    programs.ghostty.enableZshIntegration = true;

    # Formerly from Homebrew, cargo and npm. Project toolchains go in each project's devshell.
    home.packages = with pkgs; [
      act # run GitHub Actions workflows locally, in containers
      aria2
      btop
      dust # disk space usage as a tree sorted by size
      ent # measures how random a file's bytes are, to detect compressed/encrypted files
      exiftool
      f3 # checks USB sticks and SD cards for fake capacity
      fastfetch
      fd # faster, simpler find command
      ffmpeg
      kondo # deletes build leftovers (node_modules, target/) inside projects
      lazydocker
      mysql84 # client for MySQL databases; nixpkgs has no client-only package
      postgresql_18 # psql
      pandoc
      picotool
      qemu
      ripgrep
      rsync
      rustscan # fast port scanner
      smartmontools
      spicetify-cli
      typos
      typst
      wget
      codex

      aerospace
      vscodium
    ];

    home.file = {
      # Without XDG_CONFIG_HOME, lazygit on macOS reads its config from Application Support
      "Library/Application Support/lazygit/config.yml".source =
        ../dotfiles/common/.config/lazygit/config.yml;
      ".aerospace.toml".source = ../dotfiles/darwin/.aerospace.toml;

      # Zen on macOS keeps its profiles here instead of ~/.config/zen
      "Library/Application Support/Zen/profiles.ini".source = ../dotfiles/common/.config/zen/profiles.ini;
      "Library/Application Support/Zen/default/user.js".source =
        pkgs.replaceVars ../dotfiles/common/.config/zen/default/user.js
          {
            # Firefox's default; only the Linux desktop's driver needs the check skipped
            force_hardware_decoding = "false";
          };
    };

    # On macOS, Firefox-based browsers read policies from their defaults domain, not from policies.json
    targets.darwin.defaults."app.zen-browser.zen" = {
      EnterprisePoliciesEnabled = true;
    }
    // (builtins.fromJSON (builtins.readFile ../dotfiles/common/.config/zen/policies.json)).policies;
  };
}
