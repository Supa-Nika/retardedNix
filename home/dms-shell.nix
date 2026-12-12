{ config, pkgs, inputs, lib, ... }:

{
  imports = [
    inputs.dms.homeModules.dank-material-shell
  ];

  # DMS is a Wayland shell, so keep it out of the X11/i3 fallback session.
  # Gating on ConditionEnvironment=WAYLAND_DISPLAY is racy: niri imports its
  # environment into the systemd --user manager only around the time
  # graphical-session.target is reached, so on login the condition was
  # evaluated before WAYLAND_DISPLAY existed and the unit stayed skipped
  # for the whole session.  The compositor's Wayland socket, however, always
  # exists by the time the target is reached (niri.service is ordered
  # Before=graphical-session.target), so gate on the socket instead.  Under
  # i3 there is no Wayland socket, so the unit is skipped there as intended.
  systemd.user.services.dms.Unit.ConditionPathExistsGlob = "%t/wayland-*";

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