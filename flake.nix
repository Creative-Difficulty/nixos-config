{
  description = "Alex' (beginner) NixOS configuration flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    yazi.url = "github:sxyazi/yazi";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-code.url = "github:sadjow/claude-code-nix";

    # No nixpkgs follows: its fixed-output node_modules hash depends on the pinned bun
    slick.url = "github:3kh0/slick";

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Zen isn't in nixpkgs
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      lib = nixpkgs.lib;

      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;

      # Standalone Home Manager per machine. `nh home` and `home-manager switch` pick
      # homeConfigurations."$USER@<hostname>" on their own.
      mkHome =
        { system, hostVars }:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./users/common.nix
            hostVars
            inputs.agenix.homeManagerModules.default
          ];

          extraSpecialArgs = {
            inherit inputs;
            # "linux" or "darwin". A special arg, not derived from pkgs, so modules can use it in imports
            platform = if (lib.systems.elaborate system).isDarwin then "darwin" else "linux";
          };
        };
    in
    {
      nixosConfigurations = {
        nixosbtw = nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          # Give the configuration access to inputs of the flake and outputs
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/nixosbtw/configuration.nix
          ];
        }; # nixosbtw
      }; # nixosconfigurations

      homeConfigurations = {
        "alex@nixosbtw" = mkHome {
          system = "x86_64-linux";
          hostVars = ./hosts/nixosbtw/vars.nix;
        };
        # nh reads macOS's LocalHostName (`scutil --get LocalHostName`), not `hostname`
        "alexeschanz@mbp-alex-local" = mkHome {
          system = "aarch64-darwin";
          hostVars = ./hosts/mbp-alex-local/vars.nix;
        };
      };

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      # FurMark and the Xwayland workaround are Linux-only
      devShells.x86_64-linux.stress =
        let
          system = "x86_64-linux";
          # unfree.nix is a NixOS module and doesn't apply here
          stressPkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "furmark";
          };
        in
        stressPkgs.mkShell {
          name = "stress";
          packages = with stressPkgs; [
            stress-ng
            furmark
            vulkan-tools
            xrdb

            (writeShellScriptBin "stress-cpu" ''
              stress-ng --cpu 0 --vm 2 --vm-bytes 75% -t 15m "$@"
            '')
            (writeShellScriptBin "stress-gpu" ''
              # FurMark segfaults under Xwayland if no X resources are set
              xrdb -query | grep -q . || echo "Xft.dpi: 96" | xrdb -merge
              furmark --demo furmark-vk --width 1920 --height 1080 --max-time 900 --no-score-box "$@"
            '')
          ];
        };
    };
}
