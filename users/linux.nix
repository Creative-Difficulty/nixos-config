# Linux-only part of the Home Manager configuration (Hyprland desktop on NixOS)
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  unfree.allowed = [
    "slack"
    "obsidian"
  ];

  # Home Manager manages bash: ~/.profile (sourced by greetd before the session starts), ~/.bash_profile and ~/.bashrc.
  # Its ~/.bashrc doesn't load the session variables, so dotfiles/linux/.bashrc does; zsh doesn't need that.
  programs.bash = {
    enable = true;
    # NixOS already provides bash as the login shell; HM only writes its dotfiles
    package = null;
    # bashrcExtra comes before HM's "interactive only" return, like the old hand-linked .bashrc,
    # so non-interactive shells (e.g. `ssh host cmd`) still get the session variables
    bashrcExtra = builtins.readFile ../dotfiles/linux/.bashrc;
  };

  # Ghostty daemon (?) for faster window launches
  programs.ghostty.systemd.enable = true;

  # systemd 262 refuses Ghostty 1.3.1's notify-reload unit (ghostty-org/ghostty#14398); guard drops it once Ghostty > 1.3.1
  xdg.configFile."systemd/user/app-com.mitchellh.ghostty.service.d/type-dbus.conf" =
    lib.mkIf
      (
        config.programs.ghostty.systemd.enable
        && lib.versionOlder config.programs.ghostty.package.version "1.3.2"
      )
      {
        text = ''
          [Service]
          Type=dbus
        '';
      };

  # Note: Hyprland has to be enabled from the system module, home-manager just manages the configuration file
  programs.eww.enable = true;

  services.kdeconnect.enable = true;

  home.file = {
    ".local/share/applications/zen-link.desktop".source =
      ../dotfiles/linux/.local/share/applications/zen-link.desktop;

    ".config/zen/default/user.js".source =
      pkgs.replaceVars ../dotfiles/common/.config/zen/default/user.js
        {
          # Firefox only decodes video on the GPU for drivers it has validated; the desktop's needs that check skipped
          force_hardware_decoding = "true";
        };

    # Out of store so Slick can write its own settings back into the repo
    ".config/slick/slick/settings.json".source =
      config.lib.file.mkOutOfStoreSymlink "${config.vars.flakeDirectory}/dotfiles/linux/.config/slick/slick/settings.json";
  };

  home.packages = with pkgs; [
    obsidian
    zed-editor

    hyprsunset
    hyprlock
    hyprpaper
    rofi
    grimblast
    satty
    wl-clipboard # satty's copy-command
    (writeShellApplication {
      name = "capture";
      runtimeInputs = [
        rofi
        grimblast
        satty
        slurp
        wf-recorder
        wl-clipboard
        procps
      ];
      text = ''
        options="Screenshot area\nScreenshot window\nScreenshot screen\nScreenshot area → satty\nRecord area\nRecord screen"
        if pgrep -x wf-recorder >/dev/null; then
          options="Stop recording"
        fi

        choice=$(echo -e "$options" | rofi -dmenu -i -p capture) || exit 0
        video="$HOME/Videos/$(date +%Y-%m-%d_%H-%M-%S).mp4"

        case "$choice" in
          "Screenshot area") grimblast copy area ;;
          "Screenshot window") grimblast copy active ;;
          "Screenshot screen") grimblast copy output ;;
          "Screenshot area → satty") grimblast save area - | satty --filename - ;;
          "Record area") mkdir -p "$HOME/Videos" && wf-recorder -g "$(slurp)" -f "$video" ;;
          "Record screen") mkdir -p "$HOME/Videos" && wf-recorder -g "$(slurp -o)" -f "$video" ;;
          "Stop recording") pkill -INT -x wf-recorder ;;
        esac

        if [ -f "$video" ]; then
          echo "file://$video" | wl-copy -t text/uri-list
        fi
      '';
    })

    libinput
    evtest
    libratbag

    (pkgs.prismlauncher.override {
      jdks = [
        javaPackages.compiler.openjdk25 # for newer Minecraft versions
      ];
    })

    # Slick runs the official Slack's app.asar in its own Electron
    (inputs.slick.packages.${pkgs.stdenv.hostPlatform.system}.slick.override {
      slackPackage = pkgs.slack;
    })

    # Zen only reads policies from its install folder, so they can't be a plain dotfile
    (inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default.override {
      extraPolicies =
        (builtins.fromJSON (builtins.readFile ../dotfiles/common/.config/zen/policies.json)).policies;
    })

    qimgv
  ];
}
