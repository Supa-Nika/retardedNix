# TEMPORARY hardware configuration for radzieckaMaszyna3.
#
# The drive currently installed in this machine comes from radzieckaMaszyna2,
# so the file systems below are the real UUIDs of that drive (copied from
# hosts/server/hardware-configuration.nix). The CPU/kernel-module settings are
# already for this machine's Ryzen 5 3600.
#
# When the real hardware config from this machine arrives, replace this whole
# file with the output of `nixos-generate-config --show-hardware-config`.
{ config, lib, pkgs, modulesPath, ... }:

{
  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
  ];

  # Ryzen 5 3600 (Zen 2) -- SATA/NVMe/USB controllers are probed at boot.
  # "ahci" covers the SATA drive currently installed here.
  boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usbhid" "uas" "sd_mod" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-amd" ];
  boot.extraModulePackages = [ ];

  # From the radzieckaMaszyna2 drive currently installed here.
  fileSystems."/" = {
    device = "/dev/disk/by-uuid/0156ee0a-9cc1-46e8-ad3f-9921c42fd39b";
    fsType = "ext4";
  };

  swapDevices = [
    { device = "/dev/disk/by-uuid/589b4f5b-1511-4890-ad83-ece1bd9c5030"; }
  ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # Zen 2 microcode updates (same pattern the other hosts use).
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
