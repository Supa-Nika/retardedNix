{ username, ... }:

# Baseline settings shared by every "server" host in this flake:
#   - radzieckaMaszyna2  (long-lived home server)
#   - radzieckaMaszyna3  (temporary server, "serverTemp" profile)
#
# Keep machine-specific things (static IPs, Wi-Fi profiles, boot loader,
# Discord bot, ...) in the host's own configuration.nix.
{
  # SSH for remote administration. radzieckaMaszyna3's SSH currently looks
  # broken only because it boots the old server config with a static
  # 192.168.1.68 address while the machine is on USB tethering; leaving the
  # service enabled means it starts working as soon as networking is right.
  services.openssh.enable = true;

  networking.firewall = {
    enable = true;
    allowPing = true;            # this is already the default
    allowedTCPPorts = [ 22 ];    # SSH, add other ports your bot or services need

    # Ports reachable over the Tailscale interface: Minecraft (25565/TCP)
    # and Simple Voice Chat (24454/UDP).
    interfaces."tailscale0" = {
      allowedTCPPorts = [ 25565 ];
      allowedUDPPorts = [ 24454 ];
    };
  };

  # Polish locale details / keymap
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pl_PL.UTF-8";
    LC_IDENTIFICATION = "pl_PL.UTF-8";
    LC_MEASUREMENT = "pl_PL.UTF-8";
    LC_MONETARY = "pl_PL.UTF-8";
    LC_NAME = "pl_PL.UTF-8";
    LC_NUMERIC = "pl_PL.UTF-8";
    LC_PAPER = "pl_PL.UTF-8";
    LC_TELEPHONE = "pl_PL.UTF-8";
    LC_TIME = "pl_PL.UTF-8";
  };

  services.xserver.xkb = {
    layout = "pl";
    variant = "";
  };
  console.keyMap = "pl2";

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    # networkmanager: manage wired/Wi-Fi/USB-tethering links.
    extraGroups = [ "wheel" "networkmanager" ];
  };
}
