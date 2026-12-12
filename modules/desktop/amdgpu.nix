{ pkgs, ... }:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = [
      pkgs.ocl-icd
      pkgs.rocmPackages.clr.icd
    ];
  };

  hardware.amdgpu.initrd.enable = true;
  hardware.enableRedistributableFirmware = true;
  hardware.i2c.enable = true;
  services.lact.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  environment.systemPackages = with pkgs; [
    ddcutil
    amdgpu_top
    vulkan-tools
    mesa-demos
    libva-utils
    nvtop
    radeontop
    btop-rocm
  ];
}