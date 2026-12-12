{ pkgs, ... }:

{
  hardware.steam-hardware.enable = true;
  hardware.uinput.enable = true;

  programs.steam = {
    enable = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
    extest.enable = false;
    dedicatedServer.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    remotePlay.openFirewall = true;
  };

  programs.gamemode.enable = true;
  programs.gamescope.enable = true;

  environment.systemPackages = with pkgs; [
    mangohud

    # Launch Steam with extest only on Wayland
    (writeShellScriptBin "steam-auto" ''
      if [ "$XDG_SESSION_TYPE" = "wayland" ] && [ -n "$WAYLAND_DISPLAY" ]; then
        export LD_PRELOAD="${pkgs.extest}/lib/libextest.so''${LD_PRELOAD:+:$LD_PRELOAD}"
      fi
      exec steam "$@"
    '')
  ];
}