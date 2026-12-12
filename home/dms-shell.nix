{ config, pkgs, inputs, lib, ... }:

{
  imports = [
    inputs.dms.homeModules.dank-material-shell
  ];

  # DMS is a Wayland shell.  Do not try to start it in the X11/i3
  # fallback session; the service manager only has WAYLAND_DISPLAY set
  # when a Wayland compositor (niri) is running.
  systemd.user.services.dms.Unit.ConditionEnvironment = "WAYLAND_DISPLAY";

  programs.dank-material-shell = {
    enable = true;

    # Auto-start DMS as a systemd --user service (works with any
    # compositor, including niri run via greetd/tuigreet above).
    systemd = {
      enable = true;
      restartIfChanged = true;
    };



    # Feature toggles
    enableSystemMonitoring = true;   # dgop-powered system widgets
    enableVPN = true;
    enableDynamicTheming = true;     # matugen wallpaper-based theming
    enableAudioWavelength = true;    # cava audio visualizer
    enableCalendarEvents = false;    # flip on if you use khal

    # Use dgop straight from the flake for faster updates.
    # forgor
    # dgop.package = inputs.dgop.packages.${pkgs.stdenv.hostPlatform.system}.default;

    settings = lib.importJSON ./dms-shell-modules/settings.json;


    session = lib.importJSON ./dms-shell-modules/session.json;
  };
}