{ config, pkgs, lib, ... }:

# NVIDIA GPU support for server hosts.
# radzieckaMaszyna3 has a GTX 1660 (Turing). The proprietary kernel module
# is the safe choice on Turing; the open module targets newer GPUs.
{
  # This is what actually pulls the NVIDIA driver into the system, even
  # without a graphical session.
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.graphics = {
    enable = true;    # OpenGL/Vulkan userspace; also needed for CUDA apps
  };

  hardware.nvidia = {
    modesetting.enable = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    # Turing (GTX 16xx) works with the proprietary module; the open module
    # is only a good idea on Ada/Blackwell and newer.
    open = false;

    # No GPU switching, no suspend on a server.
    powerManagement.enable = false;

    # nvidia-settings is a GUI tool; not useful on a headless box.
    # (nvidia-smi comes with the driver's `bin` output either way.)
    nvidiaSettings = false;

    # Uncomment for headless compute workloads that want the GPU kept awake:
    # nvidiaPersistenced = true;
  };

  environment.systemPackages = with pkgs; [
    vulkan-tools
  ];

  # CUDA is intentionally opt-in: `cudaSupport = true` rebuilds a large
  # part of the closure. Uncomment when the box should run CUDA workloads
  # (e.g. ollama with the NVIDIA GPU).
  # nixpkgs.config.cudaSupport = true;
}
