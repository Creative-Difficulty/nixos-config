# Home Manager configuration shared by all machines. OS-specific parts live in ./linux.nix and ./darwin.nix
# (picked per host in flake.nix), per-host values (user name, home directory, ...) in hosts/<host>/vars.nix.
{
  config,
  lib,
  pkgs,
  inputs,
  isNixOS,
  ...
}:
{
  imports = [
    ../vars.nix
    ../unfree.nix
    ./programs/yazi/yazi.nix
    ./programs/direnv/direnv.nix
  ];

  yazi = {
    enable = true;
    bleedingEdge = false;
    enableCommandAlias = true;
    enableShellWrapper = true;
    # yazi.toml is deployed through the recursive .config link below
  };

  # No enable*Integration needed: Home Manager turns on shell integration for the shells it manages by
  # default, and Ghostty injects its own into bash and zsh when it starts them
  programs.ghostty = {
    enable = true;
    package = if pkgs.stdenv.hostPlatform.isDarwin then pkgs.ghostty-bin else pkgs.ghostty;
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

  age = {
    identityPaths = lib.mkIf (config.vars.masterAgeDecryptionKeyPath != null) [
      config.vars.masterAgeDecryptionKeyPath
    ];

    # Changed to this, because under home-manager you either have to manually expand the XDG_RUNTIME_DIR
    # or set it to /run/user/... or set it to something in the home directory (basically somewhere where the user has write access)
    # Tracking issue: https://github.com/ryantm/agenix/issues/300
    secretsDir = "${config.vars.homeDirectory}/agenix";

    # Always 'git add .' before rebuilding when adding a new secret as it won't be copied to the nix store (and won't be found by agenix) otherwise
    secrets.alex_github_1 = {
      file = ./secrets/alex_github_1.age;
      path = "${config.vars.homeDirectory}/keys/alex_github_1";
      # Hosts without the age key (vars.masterAgeDecryptionKeyPath = null) skip the secret
      enable = config.vars.masterAgeDecryptionKeyPath != null;
    };
    secrets.alex_nixosbtw_ssh = {
      file = ./secrets/alex_nixosbtw_ssh.age;
      path = "${config.vars.homeDirectory}/keys/alex_nixosbtw_ssh";
      enable = config.vars.masterAgeDecryptionKeyPath != null;
    };
    secrets.alex_github_passwordless = {
      file = ./secrets/alex_github_passwordless.age;
      path = "${config.vars.homeDirectory}/keys/alex_github_passwordless";
      enable = config.vars.masterAgeDecryptionKeyPath != null;
    };
  };

  home.file = {
    ".ssh/config".source = pkgs.replaceVars ../dotfiles/common/.ssh/config {
      github_key = "${config.age.secrets.alex_github_passwordless.path}";
      nixosbtw_key = "${config.age.secrets.alex_nixosbtw_ssh.path}";
    };

    # File by file, so ~/keys stays a real folder that also holds the age key and agenix's private keys
    keys = {
      source = ../dotfiles/common/keys;
      recursive = true;
    };

    ".claude/CLAUDE.md".source = ../dotfiles/common/.claude/CLAUDE.md;
    ".claude/statusline-command.sh".source = ../dotfiles/common/.claude/statusline-command.sh;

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
                (../dotfiles + "/${if pkgs.stdenv.hostPlatform.isDarwin then "darwin" else "linux"}/.config")
              ]
            );
      };
      recursive = true;
    };

    # Out of store so Zed can write its own settings back into the repo
    ".config/zed/settings.json".source =
      config.lib.file.mkOutOfStoreSymlink "${config.vars.flakeDirectory}/dotfiles/common/.config/zed/settings.json";
  };

  # Claude Code rewrites settings.json constantly, so each switch only merges in the keys that must match everywhere
  home.activation.claudeCodeFixedSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    claudeSettings=${lib.escapeShellArg "${config.home.homeDirectory}/.claude/settings.json"}
    # One "path = value" line per setting, so the log names what changed instead of diffing JSON brackets
    claudeSettingsLines() {
      ${lib.getExe pkgs.jaq} -r 'paths(scalars) as $p | "\($p | map(tostring) | join(".")) = \(getpath($p) | tojson)"' "$claudeSettings"
    }
    claudeSettingsBefore="$(claudeSettingsLines 2>/dev/null || true)"
    ${lib.hm.generators.mkImpureConfigMerger {
      inherit pkgs;
      format = "json";
      empty = "{}";
      path = "${config.home.homeDirectory}/.claude/settings.json";
      staticSettings = ../dotfiles/common/.claude/settings.fixed.json;

      # Fixed keys win, so changing one in Claude Code (e.g. its theme) only lasts until the next switch.
      # Removing a key or deny rule from settings.fixed.json leaves it on every machine, it must be deleted by hand.
      jqOperation = ''
        def merge($a; $b):
          if ($a | type) == "object" and ($b | type) == "object" then
            reduce ($b | keys[]) as $k ($a; .[$k] = merge($a[$k]; $b[$k]))
          elif ($a | type) == "array" and ($b | type) == "array" then
            $a + ($b - $a)
          else $b end;
        merge($dynamic; $static)
      '';
    }}
    # Only changed lines, so the rest of the file (tokens, env) stays out of the switch output
    if [[ ! -v DRY_RUN ]]; then
      if claudeSettingsChanges="$(${lib.getExe' pkgs.diffutils "diff"} --unchanged-line-format= \
        --old-line-format='  - %L' --new-line-format='  + %L' \
        <([[ -z "$claudeSettingsBefore" ]] || printf '%s\n' "$claudeSettingsBefore") <(claudeSettingsLines))"; then
        noteEcho "Claude Code settings.json already contains settings.fixed.json"
      else
        noteEcho "Merged settings.fixed.json into Claude Code's settings.json:"
        printf '%s\n' "$claudeSettingsChanges"
      fi
    fi
    unset -f claudeSettingsLines
    unset claudeSettings claudeSettingsBefore claudeSettingsChanges
  '';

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

  home.packages =
    with pkgs;
    [
      neovim
      tree
      lazygit
      gh
      git-lfs
      tmux
      bun
      jq # used by the Claude Code status line script
      cloc
      erdtree

      # nixd has no config file, so this host's nixpkgs and options are baked in for every editor.
      # Leave the editors' nixd settings unset, they would replace these.
      # nixd only starts option completion at launch for --nixos-options-expr (--config doesn't), so the
      # Home Manager options are merged into that one set. Each machine has its own system, so the Home
      # Manager config is picked by it. nixosbtw's options are offered on every machine, so its config
      # can be edited from the Mac too; evaluating them doesn't build anything for Linux.
      (
        let
          flake = ''(builtins.getFlake "${config.vars.flakeDirectory}")'';
          homeOptions = ''(builtins.head (builtins.filter (c: c.pkgs.stdenv.hostPlatform.system == "${pkgs.stdenv.hostPlatform.system}") (builtins.attrValues ${flake}.homeConfigurations))).options'';
          nixosOptions = "${flake}.nixosConfigurations.nixosbtw.options";
          options = "${flake}.inputs.nixpkgs.lib.recursiveUpdateUntil (_: a: b: a._type or null == \"option\" || b._type or null == \"option\") ${nixosOptions} ${homeOptions}";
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

      inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
    ]
    # The NixOS configuration installs these system-wide (hosts/<host>/configuration.nix)
    ++ lib.optionals (!isNixOS) (
      with pkgs;
      [
        git # settings live in dotfiles/common/.config/git
        btop
        fastfetch
        rsync # NixOS installs it by default; macOS only ships openrsync
        inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
      ]
    );

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;

  # This value determines the Home Manager release that your configuration is
  # compatible with. This helps avoid breakage when a new Home Manager release
  # introduces backwards incompatible changes.
  #
  # You should not change this value, even if you update Home Manager. If you do
  # want to update the value, then make sure to first check the Home Manager
  # release notes.
  home.stateVersion = "24.11"; # Please read the comment before changing.
}
