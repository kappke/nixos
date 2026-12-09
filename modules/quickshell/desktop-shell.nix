{ config, pkgs, ... }:

let
  giphySearch = pkgs.writeScriptBin "giphy-search" (
    "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ./giphy-search.py
  );
  chatgptUsage = pkgs.writeScriptBin "chatgpt-usage" (
    "#!${pkgs.python3}/bin/python3\n" + builtins.readFile ./chatgpt-usage.py
  );
  ghosttyColorsFile = "${config.home.homeDirectory}/.config/ghostty/wallpaper-colors";
  # Videos keep the palette of the last image wallpaper.
  updateGhosttyColors = pkgs.writeShellScript "update-ghostty-colors" ''
    tmp="${ghosttyColorsFile}.tmp"
    ${pkgs.wallust}/bin/wallust run --no-config --skip-sequences --quiet --print-scheme "$1" \
      | ${pkgs.gawk}/bin/awk '/^#/ { i = n++; if (i !~ /^(1|2|9|10)$/) printf "palette = %d=%s\n", i, $0 }' > "$tmp" \
      && [ -s "$tmp" ] && mv "$tmp" "${ghosttyColorsFile}"
    # SIGUSR2 makes running Ghostty instances reload their config
    ${pkgs.procps}/bin/pkill -USR2 -x ghostty || true
  '';
  # Images go through awww; videos are played by mpvpaper on top of it.
  setWallpaper = pkgs.writeShellScriptBin "set-wallpaper" ''
    wallpaper="$1"
    shift
    ${pkgs.procps}/bin/pkill -x mpvpaper || true

    case "''${wallpaper,,}" in
      *.mp4|*.mkv|*.webm|*.mov)
        exec ${pkgs.mpvpaper}/bin/mpvpaper -o "no-audio loop hwdec=auto panscan=1.0" ALL "$wallpaper"
        ;;
      *)
        ${updateGhosttyColors} "$wallpaper" &
        exec ${pkgs.awww}/bin/awww img "$@" "$wallpaper"
        ;;
    esac
  '';
  restoreWallpaper = pkgs.writeShellScript "restore-desktop-wallpaper" ''
    stateFile="${config.home.homeDirectory}/.config/quickshell/wallpaper-state"
    defaultWallpaper="${config.home.homeDirectory}/Pictures/Wallpapers/wallhaven-6llkol.png"

    if [ -r "$stateFile" ]; then
      IFS= read -r wallpaper < "$stateFile"
      if [ -f "$wallpaper" ]; then
        exec "${setWallpaper}/bin/set-wallpaper" "$wallpaper"
      fi
    fi

    exec "${setWallpaper}/bin/set-wallpaper" "$defaultWallpaper"
  '';
in
{
  fonts.fontconfig.enable = true;

  home.packages = [
    pkgs.quickshell
    pkgs.inter
    pkgs.nerd-fonts.symbols-only
    pkgs.curl
    pkgs.gcalcli
    pkgs.awww
    pkgs.mpvpaper
    setWallpaper
    pkgs.wl-clipboard
    giphySearch
    chatgptUsage
  ];

  # "?" makes the include optional, so Ghostty still starts before the first palette exists.
  programs.ghostty.settings.config-file = "?${ghosttyColorsFile}";
  # Red and green carry meaning (errors, deletions, success), so they stay fixed instead of following the wallpaper.
  programs.ghostty.settings.palette = [
    "1=#e06c75"
    "2=#98c379"
    "9=#ff7b86"
    "10=#b5e890"
  ];

  home.file.".config/quickshell/desktop-shell".source = ./desktop-shell;
  # Keep wallpaper files outside the Nix store so new images do not require a rebuild.
  home.file."Pictures/Wallpapers".source = config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/projects/nixos-config/hosts/laptop/wallpapers";

  systemd.user.services.awww-daemon = {
    Unit = {
      Description = "Wallpaper daemon";
      After = [ "sway-session.target" ];
      PartOf = [ "sway-session.target" ];
    };

    Service = {
      ExecStart = "${pkgs.awww}/bin/awww-daemon";
      ExecStartPost = restoreWallpaper;
      Restart = "on-failure";
      RestartSec = 2;
    };

    Install = {
      WantedBy = [ "sway-session.target" ];
    };
  };

  systemd.user.services.quickshell-desktop-shell = {
    Unit = {
      Description = "Quickshell desktop shell";
      After = [ "sway-session.target" ];
      PartOf = [ "sway-session.target" ];
    };

    Service = {
      ExecStart = "${pkgs.quickshell}/bin/quickshell --config desktop-shell";
      Restart = "on-failure";
      RestartSec = 2;
      Environment = [
        "XDG_CONFIG_HOME=%h/.config"
        "QT_PLUGIN_PATH=${pkgs.qt6.qtimageformats}/lib/qt-6/plugins"
      ];
    };

    Install = {
      WantedBy = [ "sway-session.target" ];
    };
  };
}
