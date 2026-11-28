# Shared by every machine: full sway desktop. Per-machine bits live in hosts/<name>/.
{ pkgs, inputs, ... }:
{
  imports = [ ./hardware-check.nix ];

  nixpkgs.config.allowUnfree = true;
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10; # each entry is a kernel + initrd on the 1 GB /boot
  boot.loader.efi.canTouchEfiVariables = true;
  time.timeZone = "Australia/Melbourne";

  networking.networkmanager.enable = true;
  services.tailscale = {
    enable = true; # first time: sudo tailscale up
    extraSetFlags = [ "--ssh" ]; # ssh in from the tailnet, e.g. herdr --remote tom@desktop
  };

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.settings.auto-optimise-store = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  users.users.tom = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "video"
    ];
    shell = pkgs.zsh;
  };
  programs.zsh.enable = true;

  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
    extraPackages = with pkgs; [
      swaylock-effects
      swayidle
    ];
  };
  services.displayManager.ly.enable = true;
  security.pam.services.gtklock = { };
  xdg.portal.wlr.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    pulse.enable = true;
  };
  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  virtualisation.docker.enable = true;

  # lets prebuilt binaries (e.g. Mason-installed tools) run
  programs.nix-ld.enable = true;

  fonts.packages = with pkgs; [
    nerd-fonts.droid-sans-mono
    nerd-fonts.fira-mono
    font-awesome
    cantarell-fonts
  ];

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    # apps like herdr write their own config before we link ours; move theirs aside instead of failing
    backupFileExtension = "hm-bak";
    overwriteBackup = true;
    extraSpecialArgs = {
      inherit inputs;
      dotfiles = "/home/tom/.local/state/dotfiles"; # points at the checkout, see core.nix
    };
    users.tom.imports = [
      ./core.nix
      ./desktop.nix
    ];
  };

  system.stateVersion = "26.05";
}
