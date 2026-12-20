{ config, pkgs, lib, ... }:

{
  imports = [
    ./hardware-configuration.nix

    # shared by every machine
    ../../modules/common/base.nix
    ../../modules/common/packages.nix
    # ZeroTier disabled in favour of Tailscale
    # ../../modules/common/zerotier.nix
    ../../modules/common/tailscale.nix

    # shared with the other server hosts (radzieckaMaszyna3)
    ../../modules/server/common.nix
    ../../modules/server/packages.nix
  ];

  # Legacy BIOS boot (no /boot partition, no NVMe on this machine)
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";
  boot.loader.grub.useOSProber = true;

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  networking.useDHCP = false;
  networking.networkmanager = {
    enable = true;
    ensureProfiles = {
      environmentFiles = [ "/etc/wifi.env" ];
      profiles.home-wifi = {
        connection = {
          id = "home-wifi";
          type = "wifi";
        };
        wifi = {
          ssid = "$WIFI_SSID";
          mode = "infrastructure";
        };
        wifi-security = {
          key-mgmt = "wpa-psk";
          psk = "$WIFI_PSK";
        };
        ipv4 = {
          method = "manual";
          address1 = "192.168.1.68/24,192.168.1.254";
          dns = "192.168.1.254;1.1.1.1;";
        };
        ipv6.method = "auto";
      };
    };
  };

  # firewall, SSH, locale/keymap and the user account are in
  # modules/server/common.nix, shared with radzieckaMaszyna3.

  services.tardbot = {
    enable = true;
    environmentFile = "/etc/tardbot.env"; # Path to file containing DISCORD_TOKEN=...
    modules = [ "music" "general" "r34" "vcmanager" ];

    # Optional extra settings / environment variables
    settings = {
      INTERLEAVE_MODE = "spread";
      YTDLP_CLIENTS = "visionos";
      TEMP_VC_CATEGORY_ID = "1454932444825260262";
      VC_COMMAND_COOLDOWN = "10";
    };
  };

  fonts.packages = [ pkgs.noto-fonts-cjk-sans ];

  system.stateVersion = "26.05";
}