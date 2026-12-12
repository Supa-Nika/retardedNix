{ config, pkgs, lib, ... }:

let
  # Session desktop files supplied by NixOS (niri + i3).
  sessions = config.services.displayManager.sessionData.desktops;
in
{
  programs.niri.enable = true;

  services.greetd = {
    enable = true;
    useTextGreeter = true;
    settings = {
      default_session = {
        # F3 in tuigreet shows the sessions: niri (the default) and the
        # single-wide-screen i3 X11 fallback.  --remember-session is
        # deliberately not used, so a one-off X11 login never replaces
        # niri as the default session.
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --asterisks --sessions ${sessions}/share/wayland-sessions --xsessions ${sessions}/share/xsessions --cmd niri-session";
        user = "greeter";
      };
    };
  };

  # NixOS never restarts a display manager on `switch` (so a rebuild does
  # not kill the running session), which also means changes to the session
  # list above only take effect after a reboot.  That is why a switched
  # i3 session kept starting with the old xsession script and put the
  # monitors back in the wrong order.  Force the restart: a switch now
  # always applies the new session setup, at the cost of ending the
  # current graphical session (the login screen comes back).
  systemd.services.greetd.restartIfChanged = lib.mkForce true;

  services.logind.settings.Login.HandlePowerKey = "poweroff";

  security.polkit.enable = true;
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.swaylock = { };

  hardware.bluetooth.enable = true;
  services.blueman.enable = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  security.rtkit.enable = true;

  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;

  xdg.portal = {
    enable = true;
    extraPortals = [ 
      pkgs.xdg-desktop-portal-gnome
      pkgs.xdg-desktop-portal-gtk 
    ];
    config.common.default = "*";
  };

  fonts.packages = with pkgs; [
    inter
    noto-fonts
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
    material-symbols
  ];

  fonts.fontconfig.defaultFonts = {
    sansSerif = [ "Inter" ];
    monospace = [ "JetBrainsMono Nerd Font" ];
  };

  xdg.mime = {
    enable = true;
    defaultApplications = {
      "inode/directory" = "org.kde.dolphin.desktop";
    };
  };

  xdg.menus.enable = true;
  environment.etc."xdg/menus/applications.menu".text = 
    builtins.readFile "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  environment.sessionVariables.XDG_MENU_PREFIX = "plasma-";
}