{ username, ... }:

# Minimal home-manager profile for the headless server.
{
  imports = [
    ./atuin.nix
  ];

  home.username = username;
  home.homeDirectory = "/home/${username}";
  home.stateVersion = "26.05";

  programs.home-manager.enable = true;

  # SSH logins attach to the shared tmux dashboard (started at boot by
  # hosts/server-temp/mc-dashboard.nix) instead of opening another
  # Minecraft console. Detach with Ctrl-b d.
  programs.bash = {
    enable = true;
    initExtra = ''
      if [[ $- == *i* && -n "''${SSH_TTY:-}" && -z "''${TMUX:-}" ]] \
         && tmux has-session -t mc 2>/dev/null; then
        exec tmux attach-session -t mc
      fi
    '';
  };
}
