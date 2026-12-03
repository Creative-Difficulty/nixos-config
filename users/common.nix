# Home Manager configuration shared by all machines. OS-specific parts live in ./linux.nix and ./darwin.nix,
# per-host values (user name, home directory, ...) in hosts/<host>/vars.nix.
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  platform = if pkgs.stdenv.hostPlatform.isDarwin then "darwin" else "linux";
in
{
  imports = [
    ../vars.nix
    ../unfree.nix
    ./programs/yazi/yazi.nix
    ./programs/direnv/direnv.nix
    ./linux.nix
    ./darwin.nix
  ];

  yazi = {
    enable = true;
    bleedingEdge = false;
    enableCommandAlias = true;
    enableShellWrapper = true;
    # yazi.toml is deployed through the recursive .config link below
  };

  programs.librewolf = {
    enable = false;
  };

  # Generates ~/.profile (sourced by greetd before the session starts), ~/.bash_profile and ~/.bashrc
  programs.bash = {
    enable = true;
    # bashrcExtra comes before HM's "interactive only" return, like the old hand-linked .bashrc,
    # so non-interactive shells (e.g. `ssh host cmd`) still get the session variables
    bashrcExtra = builtins.readFile ../dotfiles/common/.bashrc;
  };

  programs.ghostty = {
    enable = true;
    package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;

    # Bash on both; zsh integration is enabled in ./darwin.nix
    enableBashIntegration = true;
  };

  # Home Manager needs a bit of information about you and the paths it should manage.
  home.username = "${config.vars.mainUser}";
  home.homeDirectory = "${config.vars.homeDirectory}";

  programs.nh = {
    enable = true;
    # Adds `nh hm` as an alias for `nh home`
    package = pkgs.symlinkJoin {
      inherit (pkgs.nh) name meta;
      paths = [ pkgs.nh ];
      postBuild = ''
        rm $out/bin/nh
        cat > $out/bin/nh <<'EOF'
        #!${pkgs.runtimeShell}
        if [ "$1" = hm ]; then shift; set -- home "$@"; fi
        # Tab completion calls `COMPLETE=bash nh -- hm …`, so hm is the second argument there
        if [ -n "''${COMPLETE:-}" ] && [ "''${2:-}" = hm ]; then set -- "$1" home "''${@:3}"; fi
        exec ${lib.getExe pkgs.nh} "$@"
        EOF
        chmod +x $out/bin/nh
      '';
    };
    # `nh home` picks homeConfigurations."$USER@<hostname>" from flake.nix
    flake = config.vars.flakeDirectory;
    clean = {
      enable = true;
      extraArgs = [
        "--keep-since"
        "7d"
        "--keep"
        "5"
      ];
    };
  };

  age =
    let
      keyPath = config.vars.masterAgeDecryptionKeyPath;
    in
    {
      identityPaths = lib.mkIf (keyPath != null) [ keyPath ];

      # Changed to this, because under home-manager you either have to manually expand the XDG_RUNTIME_DIR
      # or set it to /run/user/... or set it to something in the home directory (basically somewhere where the user has write access)
      # Tracking issue: https://github.com/ryantm/agenix/issues/300
      secretsDir = "${config.vars.homeDirectory}/agenix";

      # Always 'git add .' before rebuilding when adding a new secret as it won't be copied to the nix store (and won't be found by agenix) otherwise
      secrets.alex_github_ssh_key = {
        file = ./secrets/alex_github_1.age;
        # Hosts without the age key (vars.masterAgeDecryptionKeyPath = null) skip the secret
        enable = keyPath != null;
        # TODO: Does this make any difference?
        #      owner = "alex";
        #      mode = "770";
      };
    };

  home.file = {
    ".ssh/config".source = pkgs.replaceVars ../dotfiles/common/.ssh/config {
      github_key = "${config.age.secrets.alex_github_ssh_key.path}";
    };

    ".gitconfig".source = ../dotfiles/common/.gitconfig;

    ".claude/CLAUDE.md".source = ../dotfiles/common/.claude/CLAUDE.md;

    # dotfiles/common/.config merged with dotfiles/<platform>/.config
    ".config/" = {
      source = pkgs.symlinkJoin {
        name = "dotfiles-config";
        paths =
          map
            (
              src:
              lib.cleanSourceWith {
                inherit src;
                filter =
                  path: _:
                  !builtins.elem path [
                    (toString ../dotfiles/common/.config/zed/settings.json)
                    (toString ../dotfiles/linux/.config/slick/slick/settings.json)
                    # Template, filled in where users/linux.nix and users/darwin.nix link it
                    (toString ../dotfiles/common/.config/zen/default/user.js)
                  ];
              }
            )
            (
              lib.filter builtins.pathExists [
                ../dotfiles/common/.config
                (../dotfiles + "/${platform}/.config")
              ]
            );
      };
      recursive = true;
    };

    # Out of store so Zed can write its own settings back into the repo
    ".config/zed/settings.json".source =
      config.lib.file.mkOutOfStoreSymlink "${config.vars.flakeDirectory}/dotfiles/common/.config/zed/settings.json";
  };

  # Shared by bash and zsh; HM writes them into each enabled shell's config
  home.shellAliases = {
    bun = "bun --bun";
  };

  # Home Manager can also manage your environment variables through
  # 'home.sessionVariables'. These will be explicitly sourced when using a
  # shell provided by Home Manager. If you don't want to manage your shell
  # through Home Manager then you have to manually source 'hm-session-vars.sh'
  # located at either
  #
  #  ~/.nix-profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  ~/.local/state/nix/profiles/profile/etc/profile.d/hm-session-vars.sh
  #
  # or
  #
  #  /etc/profiles/per-user/alex/etc/profile.d/hm-session-vars.sh
  #
  home.sessionVariables = {
    EDITOR = "nvim";
  };

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please read the comment before changing.

  # The home.packages option allows you to install Nix packages into your
  # environment.
  home.packages = with pkgs; [
    neovim
    tree
    lazygit
    gh
    git-lfs
    tmux

    # nixd has no config file, so this host's nixpkgs and options are baked in for every editor.
    # Leave the editors' nixd settings unset, they would replace these.
    # nixd only starts option completion at launch for --nixos-options-expr (--config doesn't), so the
    # Home Manager options are merged into that one set. Each machine has its own system, so the configs
    # are picked by it.
    (
      let
        flake = ''(builtins.getFlake "${config.vars.flakeDirectory}")'';
        forThisSystem =
          outputs:
          ''(builtins.head (builtins.filter (c: c.pkgs.stdenv.hostPlatform.system == "${pkgs.stdenv.hostPlatform.system}") (builtins.attrValues ${flake}.${outputs})))'';
        homeOptions = "${forThisSystem "homeConfigurations"}.options";
        options =
          if pkgs.stdenv.hostPlatform.isLinux then
            "${flake}.inputs.nixpkgs.lib.recursiveUpdateUntil (_: a: b: a._type or null == \"option\" || b._type or null == \"option\") ${forThisSystem "nixosConfigurations"}.options ${homeOptions}"
          else
            homeOptions;
      in
      pkgs.symlinkJoin {
        inherit (pkgs.nixd) name meta;
        paths = [ pkgs.nixd ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/nixd \
            --add-flag ${lib.escapeShellArg "--nixpkgs-expr=import ${flake}.inputs.nixpkgs { }"} \
            --add-flag ${lib.escapeShellArg "--nixos-options-expr=${options}"}
        '';
      }
    )
    jq # used by the Claude Code status line script
    cloc
    erdtree

    inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.claude-code

    # # It is sometimes useful to fine-tune packages, for example, by applying
    # # overrides. You can do that directly here, just don't forget the
    # # parentheses. Maybe you want to install Nerd Fonts with a limited number of
    # # fonts?
    # (pkgs.nerdfonts.override { fonts = [ "FantasqueSansMono" ]; })

    # # You can also create simple shell scripts directly inside your
    # # configuration. For example, this adds a command 'my-hello' to your
    # # environment:
    # (pkgs.writeShellScriptBin "my-hello" ''
    #   echo "Hello, ${config.home.username}!"
    # '')
  ];

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
