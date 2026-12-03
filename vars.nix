# Per-host values are set in hosts/<host>/vars.nix, which both the NixOS configuration and the host's
# Home Manager configuration import. The defaults below only derive values from those.
{ lib, config, ... }:
{
  options.vars = {
    mainUser = lib.mkOption {
      description = "Name of the main user of the system";
      type = lib.types.str;
    };

    hostName = lib.mkOption {
      description = "Host name of the machine; homeConfigurations are named \"<mainUser>@<hostName>\"";
      type = lib.types.str;
    };

    mainUserUid = lib.mkOption {
      description = "Uid of the main user of the system";
      type = lib.types.int;
    };

    homeDirectory = lib.mkOption {
      description = "Home directory of the main user of the system";
      default = "/home/${config.vars.mainUser}";
      type = lib.types.path;
    };

    flakeDirectory = lib.mkOption {
      description = "Where this repository is cloned on the host";
      default = "${config.vars.homeDirectory}/nixos-config";
      type = lib.types.path;
    };

    masterAgeDecryptionKeyPath = lib.mkOption {
      description = "Age identity of the main user that decrypts the agenix secrets. null if the host has none yet, which disables the secrets there.";
      default = "${config.vars.homeDirectory}/keys/${config.vars.mainUser}_secrets_1";
      type = lib.types.nullOr lib.types.path;
    };

    lanInterface = lib.mkOption {
      description = "Network interface of the home LAN, the only one firewall ports are opened on";
      type = lib.types.str;
    };

    # timeZone = lib.mkOption {
    #   description = "The time zone for the system";
    #   default = "UTC";
    # };
  };
}
