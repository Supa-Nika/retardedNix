# PLACEHOLDER -- this is NOT the real hardware configuration.
#
# radzieckaMaszyna3's hardware config will be sent later. Replace this whole
# file with the real one, generated on the machine:
#
#   nixos-generate-config --show-hardware-config
#
# or copy /etc/nixos/hardware-configuration.nix from the machine. Until then
# the file systems below are missing on purpose, so this config evaluates but
# is not safe to switch to.
{ config, lib, pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # Ryzen 5 3600 (Zen 2) -- SATA/NVMe/USB controllers are probed at boot.
  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "uas" "sd_mod" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  # TODO: paste the real values from nixos-generate-config, e.g.
  # fileSystems."/" = {
  #   device = "/dev/disk/by-uuid/...";
  #   fsType = "ext4";
  # };
  # fileSystems."/boot" = {
  #   device = "/dev/disk/by-uuid/...";
  #   fsType = "vfat";
  #   options = [ "fmask=0077" "dmask=0077" ];
  # };
  # swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # Zen 2 microcode updates (same pattern the other hosts use).
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
