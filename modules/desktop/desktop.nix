{ config, pkgs, ... }:

let
  # sessions = config.services.displayManager.sessionData.desktops;

  # Runs inside the X server before the session starts
  # xsessionWrapper = pkgs.writeShellScript "xsession-wrapper" ''
  #   ${pkgs.xorg.xrandr}/bin/xrandr \
  #     --output HDMI-A-1 --mode 1920x1080 --rate 75 --pos 0x0 --primary \
  #     --output HDMI-A-2 --mode 1920x1080 --rate 75 --pos 1920x0
  #   ${pkgs.xorg.xrandr}/bin/xrandr --setmonitor RACE 3840/1060x1080/300+0+0 HDMI-A-1,HDMI-A-2
  #   exec "$@"
  # '';
  in
{
  programs.niri.enable = true;

  # services.xserver = {
  #   enable = true;
  #   windowManager.i3.enable = true;
  #   displayManager.startx.enable = true;
  # };

  services.greetd = {
    enable = true;
    settings = {
      default_session = {
        command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --remember-session --asterisks --cmd niri-session";
        user = "greeter";
      };
    };
    # settings.default_session = {
    #   command = ''
    #     ${pkgs.tuigreet}/bin/tuigreet \
    #       --time --remember --remember-session --asterisks \
    #       --sessions ${sessions}/share/wayland-sessions \
    #       --xsessions ${sessions}/share/xsessions \
    #       --xsession-wrapper "/run/current-system/sw/bin/startx ${xsessionWrapper} --" \
    #       --cmd niri-session
    #   '';
    #   user = "greeter";
    # };
  };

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

  xdg.mime.enable = true;
  xdg.menus.enable = true;
  environment.etc."xdg/menus/applications.menu".text = 
    builtins.readFile "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";

  environment.sessionVariables.XDG_MENU_PREFIX = "plasma-";
}