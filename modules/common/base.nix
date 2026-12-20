{ hostname, ... }:

# Settings shared by every machine.
{
  networking.hostName = hostname;

  programs.bash = {
    enable = true;
  };

  environment.sessionVariables = {
    OPENCODE_ENABLE_EXA = "1";
  };

  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "en_US.UTF-8";

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
}
