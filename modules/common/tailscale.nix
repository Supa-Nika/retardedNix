{ config, ... }:

# Tailscale mesh VPN, replacing ZeroTier on every device.
#
# Keys are NOT in the repo:
#   - auth key:  /etc/tailscale/authkey   (root:root, chmod 600)
#   - node state: /var/lib/tailscale/tailscaled.state (managed by tailscaled)
# Once a node has logged in, its identity lives in the state file, so the
# auth key is only needed on first join (or after deleting the state).
{
  services.tailscale = {
    enable = true;

    # Allow direct (non-relayed) connections through the firewall.
    openFirewall = true;

    # Read the auth key from the file above on first boot. Keep this
    # commented until the file exists, otherwise tailscaled-autoconnect
    # fails on every boot.
    # authKeyFile = "/etc/tailscale/authkey";

    # "client" lets this device use exit nodes / subnet routes.
    # On a machine that should advertise routes or be an exit node,
    # change it to "both" and run `tailscale up --advertise-exit-node`
    # (or --advertise-routes=...) once.
    useRoutingFeatures = "client";
  };

  # Tailnet traffic is trusted, like the old ZeroTier interface was.
  networking.firewall.trustedInterfaces = [ config.services.tailscale.interfaceName ];
}
