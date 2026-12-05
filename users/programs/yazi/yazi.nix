{
  lib,
  config,
  inputs,
  pkgs,
  ...
}:

let
  bashZshShellWrapper = import ./shellWrapper.nix {
    wrapperName = config.yazi.shellWrapperName;
  };

  # The wrappers are plain bash/zsh functions, so the same text goes into both shells.
  # programs.zsh is only enabled on darwin; on Linux its initContent is never written.
  shellInit = lib.concatStringsSep "\n" (
    lib.optional config.yazi.enableShellWrapper bashZshShellWrapper
    ++ lib.optional config.yazi.enableCommandAlias ''
      ${config.yazi.commandAlias}() {
        yazi "$@"
      }
    ''
  );

  shellExtras = {
    programs.bash.initExtra = shellInit;
    programs.zsh.initContent = shellInit;

    assertions = [
      {
        assertion =
          !(config.yazi.enableShellWrapper || config.yazi.enableCommandAlias)
          || !(config.programs.fish.enable || config.programs.nushell.enable);
        message = "yazi: the shell wrapper and command alias only support bash and zsh; fish and nushell would get neither.";
      }
    ];
  };
in
{
  options = {
    yazi.enable = lib.mkEnableOption "Whether to install yazi";
    yazi.bleedingEdge = lib.mkEnableOption "Whether to build yazi from the latest GitHub commit";

    yazi.enableShellWrapper = lib.mkEnableOption "Whether to enable the bash/Zsh wrapper";
    yazi.shellWrapperName = lib.mkOption {
      type = lib.types.str;
      default = "yy";
      description = "Name of the shell wrapper function";
    };

    yazi.enableCommandAlias = lib.mkEnableOption "Whether to alias the `yazi` command to something else";
    yazi.commandAlias = lib.mkOption {
      type = lib.types.str;
      default = "y";
      description = "Alias for the `yazi` command (without the shell wrapper)";
    };

    yazi.configFilePath = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = ../../../dotfiles/common/.config/yazi/yazi.toml;
      description = "Path to a yazi.toml. If null, no config is deployed and yazi's defaults apply.";
    };
  };

  config = lib.mkIf config.yazi.enable (
    lib.mkMerge [
      (lib.mkIf config.yazi.bleedingEdge {
        home.packages = [
          inputs.yazi.packages.${pkgs.stdenv.hostPlatform.system}.default
          # TODO: Why is this dependency required?
          pkgs.file
        ];
      })

      (lib.mkIf (!config.yazi.bleedingEdge) {
        programs.yazi = {
          enable = true;
          # The wrapper from ./bashZshShellWrapper is used instead, also with bleedingEdge
          enableBashIntegration = false;
          enableZshIntegration = false;
          settings = lib.mkIf (config.yazi.configFilePath != null) (
            builtins.fromTOML (builtins.readFile config.yazi.configFilePath)
          );
        };
      })

      shellExtras
    ]
  );
}
