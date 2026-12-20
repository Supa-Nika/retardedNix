{ pkgs, username, ... }:

# Boot-time tmux dashboard for the JewSMPplus Minecraft server:
#
#   +----------------------+----------+
#   |                      |  htop    |
#   |   Minecraft console  |----------|
#   |                      |  shell   |
#   +----------------------+----------+
#
# The service starts the server through start-watchdog.sh (crash restarts)
# and keeps the session alive after boot. SSH logins attach to that same
# session (see home/server.nix), so they never start a second server.
#
# The pack is not managed by Nix (it has world data, logs, updates, ...).
# Put it at /home/mieciu/serverpack, e.g. from the machine that has the
# PrismLauncher instance:
#
#   rsync -av ~/.local/share/PrismLauncher/instances/JewSMPplus/serverpack/ \
#     radzieckaMaszyna3:/home/mieciu/serverpack/
#
# (No --delete: the server's world/ and logs/ must survive a sync.)

let
  session = "mc";
  serverDir = "/home/${username}/serverpack";

  # Runs the server console and leaves a shell behind when it exits, so a
  # crash-limit stop can still be inspected in the pane.
  mcConsole = pkgs.writeShellScript "mc-console" ''
    cd "${serverDir}" || exit 1
    "${pkgs.bash}/bin/bash" ./start-watchdog.sh
    status=$?
    echo
    echo "Minecraft console exited with status $status."
    echo "Last log: ${serverDir}/logs/latest.log"
    echo "This pane is now a spare shell (Ctrl-d to close it)."
    exec "${pkgs.bash}/bin/bash"
  '';

  dashboard = pkgs.writeShellApplication {
    name = "mc-dashboard";
    runtimeInputs = with pkgs; [ tmux htop bash coreutils ];
    text = ''
      set -euo pipefail

      session="${session}"
      server_dir="${serverDir}"

      # Already running (e.g. service restarted while attached): never
      # start a second Minecraft instance.
      if tmux has-session -t "$session" 2>/dev/null; then
        exit 0
      fi

      if [ ! -f "$server_dir/start-watchdog.sh" ]; then
        echo "mc-dashboard: $server_dir/start-watchdog.sh not found." >&2
        echo "Sync the server pack first, e.g.:" >&2
        echo "  rsync -av ~/.local/share/PrismLauncher/instances/JewSMPplus/serverpack/ radzieckaMaszyna3:$server_dir/" >&2
        exit 1
      fi

      # Build the layout with plain shells first, then turn the left pane
      # into the Minecraft console. If the console died right away the
      # session would otherwise disappear before the other panes exist.
      tmux new-session -d -s "$session" -n dashboard -c "$server_dir"
      tmux split-window -h -l 40% -t "$session:0" -c "$HOME" htop
      tmux split-window -v -t "$session:0.1" -c "$HOME"
      tmux respawn-pane -k -t "$session:0.0" -c "$server_dir" "${mcConsole}"

      tmux select-pane -t "$session:0.0"
    '';
  };
in
{
  # Run the user service at boot even when nobody is logged in, so the
  # Minecraft server is up as soon as the machine is.
  users.users.${username}.linger = true;

  systemd.user.services.mc-dashboard = {
    description = "JewSMPplus Minecraft console dashboard (tmux)";
    wantedBy = [ "default.target" ];

    # Everything the server scripts need: java for NeoForge, python3 for
    # watchdog.py, tmux/htop for the panes.
    path = with pkgs; [ tmux htop jdk21_headless python3 bash coreutils ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${dashboard}/bin/mc-dashboard";

      # Stopping the unit stops the whole tmux server and its panes.
      # Minecraft gets SIGTERM and saves the world on shutdown.
      KillMode = "control-group";
      KillSignal = "SIGTERM";
      TimeoutStopSec = 120;
    };
  };

  # Minecraft server port.
  networking.firewall.allowedTCPPorts = [ 25565 ];
}
