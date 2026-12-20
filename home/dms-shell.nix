{ config, pkgs, inputs, lib, ... }:

{
  imports = [
    inputs.dms.homeModules.dank-material-shell
  ];

  # DMS is a Wayland shell, so it must not run in the X11/i3 fallback
  # session.  Bind it to niri's own unit instead of graphical-session.target:
  # the systemd --user manager can outlive a session switch (a stale closing
  # X11 session keeps it alive), so graphical-session.target stays active
  # from the i3 login and units wanted by it are never started again when
  # niri comes back.  niri.service is started for every niri session, so DMS
  # follows it on start and is stopped with it.
  programs.dank-material-shell.systemd.target = "niri.service";

  # nm-applet is installed system-wide (i3's extraPackages) and autostarts
  # via xdg-desktop-autostart.  DMS is the only tray on niri, so hiding it
  # here keeps it out of the niri bar while leaving it untouched elsewhere.
  systemd.user.services.dms.Service.Environment = [ "DMS_HIDE_TRAYIDS=nm-applet" ];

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