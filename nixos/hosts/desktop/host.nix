# Hand-written settings for the desktop (hardware-configuration.nix is generated).
{
  # The firmware advertises a TPM 2.0, but tpm_crb can't claim it ("ACPI region
  # does not cover the entire command/response buffer", -EBUSY), so /dev/tpmrm0
  # never appears and systemd waits for it forever, hanging boot and
  # nixos-rebuild at sysinit-reactivation.target. Nothing here uses the TPM.
  systemd.tpm2.enable = false;
}
