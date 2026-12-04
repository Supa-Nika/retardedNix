{ config, pkgs, ... }:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # amdgpu needs firmware blobs; the 9070 XT won't work properly without this
  hardware.enableRedistributableFirmware = true;

  hardware.i2c.enable = true;
  environment.systemPackages = [ pkgs.ddcutil pkgs.amdgpu_top ];

  services.lact.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };
}