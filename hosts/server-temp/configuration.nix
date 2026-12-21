{ config, pkgs, lib, username, ... }:

# radzieckaMaszyna3 -- temporary server ("serverTemp" profile).
# Ryzen 5 3600 (Zen 2), 16 GB RAM, GTX 1660.
#
# It currently runs on the drive from radzieckaMaszyna2, so until it is
# reinstalled the machine boots the old server config (static 192.168.1.68,
# home Wi-Fi profile). That is why SSH/ping to .68 fails while on USB
# tethering. This config uses DHCP via NetworkManager instead.
{
  imports = [
    ./hardware-configuration.nix

    # shared by every machine
    ../../modules/common/base.nix
    ../../modules/common/packages.nix
    # ZeroTier disabled in favour of Tailscale
    # ../../modules/common/zerotier.nix
    ../../modules/common/tailscale.nix

    # shared with radzieckaMaszyna2 (the long-lived server)
    ../../modules/server/common.nix
    ../../modules/server/packages.nix

    # NVIDIA driver for the GTX 1660
    ../../modules/server/nvidia.nix

    # tmux dashboard (Minecraft console + htop + spare shell) at boot
    ./mc-dashboard.nix
  ];

  security.sudo.extraRules = [{
    users = [ "mieciu" ];
    commands = [{
      command = "/run/current-system/sw/bin/shutdown -h now";
      options = [ "NOPASSWD" ];
    }];
  }];

  # Boot loader: the drive currently installed here is the one from
  # radzieckaMaszyna2, which boots through legacy-BIOS GRUB on /dev/sda.
  # Enable the same setup so this config is bootable now; if the machine's
  # own hardware config says UEFI, switch to systemd-boot instead.
  boot.loader.grub.enable = true;
  boot.loader.grub.device = "/dev/sda";

  # Temporary machine: DHCP is fine. If it ever needs a stable address,
  # add a NetworkManager profile like radzieckaMaszyna2 has.
  networking.networkmanager.enable = true;

  # Turn off the motherboard RGB LEDs (Gigabyte B450 AORUS PRO, IT8295 on
  # the SMBus) at every boot. The controller is only reachable with root
  # privileges, hence a system service. For the LEDs to stay dark before
  # Linux boots as well, disable RGB lighting in the BIOS too.
  systemd.services.gigabyte-leds-off = {
    description = "Turn off Gigabyte B450 AORUS PRO RGB LEDs";
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.python3}/bin/python3 ${./leds-off.py}";
    };
  };

  # 16 GB RAM: compressed RAM swap means no swap partition is needed.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
  };

  # Optional Discord bot on this machine: it needs /etc/tardbot.env with
  # DISCORD_TOKEN=... first. The flake already imports the tardbot module
  # for this host, so uncommenting this is enough.
  # services.tardbot = {
  #   enable = true;
  #   environmentFile = "/etc/tardbot.env";
  #   modules = [ "music" "general" "r34" "vcmanager" ];
  #   settings = {
  #     INTERLEAVE_MODE = "spread";
  #     YTDLP_CLIENTS = "visionos";
  #     TEMP_VC_CATEGORY_ID = "1454932444825260262";
  #     VC_COMMAND_COOLDOWN = "10";
  #   };
  # };

  system.stateVersion = "26.05";
}
