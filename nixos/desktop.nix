# Sway desktop apps and their configs.
{ config, pkgs, dotfiles, ... }:
let
  link = path: config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/${path}";
in
{
  home.packages = with pkgs; [
    alacritty
    rofi
    waybar
    i3status-rust
    swaynotificationcenter
    nwg-displays
    gtklock
    networkmanagerapplet
    playerctl
    pulseaudio # pactl
    pavucontrol
    brightnessctl
    grim
    slurp
    swappy
    wl-clipboard # clip-copy, nvim clipboard
    firefox
    herdr-desktop # herdr-app; finds herdr-core itself
    herdr-core # hc, to drive the app's terminals from a shell
    python3 # the Annotator mod checks for updates with python3 and locks its editors until that answers
    dracula-theme
    papirus-icon-theme
  ];

  # matches gtk-cursor-theme-name in the gtk configs; sway sets it via `seat` in its config
  home.pointerCursor = {
    enable = true;
    package = pkgs.adwaita-icon-theme;
    name = "Adwaita";
    size = 24;
  };

  home.file = {
    ".alacritty.toml".source = link "alacritty/.alacritty.toml";
    ".gtkrc-2.0".source = link "gtk/.gtkrc-2.0";
  };

  xdg.configFile = {
    "sway".source = link "sway/.config/sway";
    "environment.d/env.conf".source = link "sway/.config/environment.d/env.conf";
    "waybar".source = link "waybar/.config/waybar";
    "rofi".source = link "rofi/.config/rofi";
    "swaync".source = link "swaync/.config/swaync";
    "gtklock".source = link "gtklock/.config/gtklock";
    "i3status-rust".source = link "i3status-rust/.config/i3status-rust";
    "nwg-displays".source = link "nwg-displays/.config/nwg-displays";
    "gtk-3.0/settings.ini".source = link "gtk/.config/gtk-3.0/settings.ini";
    "herdr-app/settings.json".source = link "herdr-app/.config/herdr-app/settings.json";
    "herdr-app/themes/dracula.json".source = link "herdr-app/.config/herdr-app/themes/dracula.json";
  };
}
