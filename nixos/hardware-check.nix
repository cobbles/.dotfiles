# Placeholder hardware configs set hardwarePlaceholder. They have no initrd
# kernel modules, so a machine built from one can't find its disk at boot.
{ config, lib, ... }:
{
  options.hardwarePlaceholder = lib.mkOption {
    type = lib.types.bool;
    default = false;
    description = "This machine still has the placeholder hardware-configuration.nix.";
  };

  config.assertions = [
    {
      assertion = !config.hardwarePlaceholder;
      message = ''
        hosts/${config.networking.hostName}/hardware-configuration.nix is still the placeholder,
        so this machine would not find its disk at boot. On that machine run:
          nixos-generate-config --show-hardware-config > nixos/hosts/${config.networking.hostName}/hardware-configuration.nix
        then commit it.
      '';
    }
  ];
}
