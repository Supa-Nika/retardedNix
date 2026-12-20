{ config, pkgs, ... }:

{
  boot.kernelPackages = pkgs.linuxPackages_zen;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 5;

  # amdgpu is loaded early via hardware.amdgpu.initrd.enable (see amdgpu.nix)

  boot.extraModulePackages = [
    config.boot.kernelPackages.v4l2loopback
  ];

  boot.kernelModules = [
    "v4l2loopback"
    "i2c-dev"
    "udmabuf"
  ];

  boot.extraModprobeConfig = ''
    options v4l2loopback devices=2 video_nr=10,11 card_label="DroidCam,OBS Virtual Camera" exclusive_caps=1,1
  '';

  boot.supportedFilesystems = [ "ntfs" "exfat" "btrfs" ];

  zramSwap = {
    enable = true;
    algorithm = "zstd";
    # NixOS uses the smaller of memoryPercent and memoryMax, so keep the
    # percentage high and let memoryMax pin zram at 16 GiB.
    memoryPercent = 100;
    memoryMax = 16 * 1024 * 1024 * 1024;
    priority = 100;
  };

  # Hibernation is intentionally disabled: no swapfile, no resume device.
  systemd.sleep.settings.Sleep.AllowHibernation = false;

}