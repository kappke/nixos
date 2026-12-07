{ pkgs, lib, ... }:

{
  services.flameshot = {
    enable = true;
    package = lib.mkDefault pkgs.flameshot;
  };

  home.packages = with pkgs; [
    grim
    slurp
    playerctl
    pulseaudio
    brightnessctl
    wl-clipboard
    lan-mouse
  ];
}
