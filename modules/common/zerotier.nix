{ ... }:

# ZeroTier is disabled in favour of Tailscale
# (see modules/common/tailscale.nix).
#
# To go back:
#   1. uncomment the block below,
#   2. re-add ../../modules/common/zerotier.nix to the host's imports
#      (the import lines are commented out in every host).
{
  # services.zerotierone = {
  #   enable = true;
  #   joinNetworks = [
  #     "633e31d8a270dc4a"
  #   ];
  # };
  #
  # networking.firewall.allowedUDPPorts = [ 9993 ];
}
