{ pkgs, ... }:

{
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = [ pkgs.rocmPackages.clr.icd ];
  };

  hardware.amdgpu.initrd.enable = true;
  # amdgpu needs firmware blobs; the 9070 XT won't work properly without this
  hardware.enableRedistributableFirmware = true;

  hardware.i2c.enable = true;

  services.lact.enable = true;

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  environment.systemPackages = with pkgs; [
    ddcutil
    amdgpu_top
    vulkan-tools      # vulkaninfo
    mesa-demos        # glxinfo
    libva-utils       # vainfo
    nvtop
    radeontop
    btop-rocm
  ];
}
