{ inputs, ... }:

{
  imports = [ inputs.clippit.homeManagerModules.default ];

  programs.clippit = {
    enable = true;

    # Hyprland/Sway: the GNOME extension and shortcuts don't apply, and the doctor
    # would keep "fixing" GNOME keys.
    # Launcher, spell checker and assistant for Hyprland (instead of the GNOME extension).
    quickshell = true;
    gnomeExtension = false;
    historyShortcut = null;
    freeAltSpace = false;
    doctor = false;

    settings = {
      tema = "aurora-dark";
      ia_doutor = false;
      # Launcher & co. come from the binds below, not from runtime binds.
      atalhos_globais = false;
    };

    historySettings = {
      general.max_history_items = 500;
      ui.language = "pt";
    };
  };

  # Clippit's global shortcuts as real Hyprland binds.
  hyprland.extraConfig = ''
    hl.bind("SUPER + D", hl.dsp.exec_cmd("clippit-shell lancador"))
    hl.bind("ALT + C", hl.dsp.exec_cmd("clippit-shell historico"))
    hl.bind("ALT + I", hl.dsp.exec_cmd("clippit-shell ia"))
    hl.bind("ALT + A", hl.dsp.exec_cmd("clippit-shell acoes"))
    hl.bind("ALT + K", hl.dsp.exec_cmd("clippit-shell assistente"))
    hl.bind("CTRL + SHIFT + E", hl.dsp.exec_cmd("clippit-shell modo_jogo"))
  '';
}
