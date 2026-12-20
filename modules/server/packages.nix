{ pkgs, ... }:

# Packages that make sense on every server in this flake.
# Desktop-only tools live in modules/desktop; machine-specific extras
# (CUDA tools, bot dependencies, ...) go in the host's configuration.nix.
{
  environment.systemPackages = with pkgs; [
    btop            # nicer process/CPU/RAM monitor
    lm_sensors      # temperature sensors
    smartmontools   # disk health (smartctl)
    pciutils        # lspci, useful to identify the GPU
    usbutils        # lsusb
    nvtop           # GPU monitor, works with both NVIDIA and AMD
    rsync
    tmux            # keep long builds alive across SSH drops
  ];
}
