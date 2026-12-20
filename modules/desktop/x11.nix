{ config, pkgs, lib, ... }:

let
  inherit (lib) getExe;

  # -------------------------------------------------------------------
  # One wide logical monitor
  # -------------------------------------------------------------------
  # Physical left-to-right order, matching home/niri/config.kdl:
  #
  #   iiyama PL2474H  75 Hz  -> left   (x=0)
  #   AOC 25G42E     200 Hz  -> right  (x=1920)
  #
  # X11 names the connectors HDMI-2 / HDMI-1 respectively (the kernel and
  # niri use HDMI-A-2 / HDMI-A-1), so the order has to be stated
  # explicitly: plain xrandr order would put the AOC on the left.
  # Outputs that are not listed here are appended in xrandr order.
  monitorLayout = [
    { output = "HDMI-2"; mode = "1920x1080"; rate = "74.97"; }  # iiyama, left
    { output = "HDMI-1"; mode = "1920x1080"; rate = "200.00"; } # AOC, right
  ];

  preferredOutputs = map (m: m.output) monitorLayout;

  # Mode/rate per known output, with a preferred-mode fallback.
  outputModeCases = lib.concatMapStrings (m: ''
        ${m.output}) $XRANDR --output "${m.output}" --mode ${m.mode} --rate ${m.rate} 2>/dev/null \
          || $XRANDR --output "${m.output}" --auto ;;
    '') monitorLayout;

  # X11 window managers treat every RandR monitor as a separate screen.
  # To make both physical displays act like a single ultrawide one we
  # lay the outputs out side by side and then merge them into one
  # manual RandR monitor called "WIDE".  i3 (and every other RandR
  # client) then sees a single screen spanning all outputs.
  xrandrWide = pkgs.writeShellScriptBin "xrandr-wide" ''
    set -euo pipefail

    XRANDR="${pkgs.xrandr}/bin/xrandr"

    # The X server may still be probing outputs when the session starts.
    connected=()
    for _ in $(seq 1 40); do
      mapfile -t connected < <($XRANDR --query | ${pkgs.gawk}/bin/awk '/ connected/ { print $1 }')
      [ "''${#connected[@]}" -gt 0 ] && break
      sleep 0.25
    done
    [ "''${#connected[@]}" -gt 0 ] || exit 0

    # Left-to-right order: the monitors from monitorLayout first, then any
    # other connected output in the order xrandr reports it.
    outputs=()
    for want in ${lib.escapeShellArgs preferredOutputs}; do
      for have in "''${connected[@]}"; do
        [ "$have" = "$want" ] && outputs+=("$have")
      done
    done
    for have in "''${connected[@]}"; do
      seen=""
      for output in "''${outputs[@]}"; do
        [ "$output" = "$have" ] && seen=1
      done
      [ -n "$seen" ] || outputs+=("$have")
    done

    # Bring every connected output up at the same mode/rate niri uses.
    # Drop a leftover WIDE monitor first: the X server refuses to change
    # the mode/position of an output that is already part of a monitor.
    $XRANDR --delmonitor WIDE 2>/dev/null || true

    set_mode() {
      case "$1" in
        ${outputModeCases}*) $XRANDR --output "$1" --auto ;;
      esac
    }
    for output in "''${outputs[@]}"; do
      set_mode "$output" || true
    done

    x=0
    total_width=0
    total_mm_width=0
    max_height=0
    max_mm_height=0
    joined=""

    for output in "''${outputs[@]}"; do
      line=$($XRANDR --query | ${pkgs.gawk}/bin/awk -v o="$output" '$1 == o { print; exit }')
      geometry=$(printf '%s\n' "$line" | ${pkgs.gnugrep}/bin/grep -oE '[0-9]+x[0-9]+\+[0-9]+\+[0-9]+' | ${pkgs.coreutils}/bin/head -n1 || true)
      [ -n "$geometry" ] || continue

      width=''${geometry%%x*}
      rest=''${geometry#*x}
      height=''${rest%%+*}

      physical=$(printf '%s\n' "$line" | ${pkgs.gnugrep}/bin/grep -oE '[0-9]+mm x [0-9]+mm' | ${pkgs.coreutils}/bin/head -n1 || true)
      if [ -n "$physical" ]; then
        mm_width=''${physical%%mm*}
        mm_height=''${physical##* x }
        mm_height=''${mm_height%%mm*}
      else
        # Fall back to 96 dpi if the output does not report a physical size.
        mm_width=$((width * 254 / 960))
        mm_height=$((height * 254 / 960))
      fi

      if [ -z "$joined" ]; then
        $XRANDR --output "$output" --primary --pos 0x0
      else
        $XRANDR --output "$output" --pos "''${x}x0"
      fi

      x=$((x + width))
      total_width=$((total_width + width))
      total_mm_width=$((total_mm_width + mm_width))
      [ "$height" -gt "$max_height" ] && max_height=$height
      [ "$mm_height" -gt "$max_mm_height" ] && max_mm_height=$mm_height
      joined="''${joined:+$joined,}$output"
    done

    [ -n "$joined" ] || exit 0

    $XRANDR --setmonitor WIDE \
      "''${total_width}/''${total_mm_width}x''${max_height}/''${max_mm_height}+0+0" \
      "$joined"
  '';

  # -------------------------------------------------------------------
  # Small X11 helpers for the niri-equivalent keybinds
  # -------------------------------------------------------------------
  i3PowerMenu = pkgs.writeShellScriptBin "i3-power-menu" ''
    set -euo pipefail
    choice=$(printf '%s\n' "Lock" "Log out" "Suspend" "Reboot" "Power off" | ${getExe pkgs.rofi} -dmenu -i -p "Power" || true)
    case "$choice" in
      Lock) exec i3lock -c 000000 ;;
      "Log out") exec i3-msg exit ;;
      Suspend) exec systemctl suspend ;;
      Reboot) exec systemctl reboot ;;
      "Power off") exec systemctl poweroff ;;
    esac
  '';

  i3ControlCenter = pkgs.writeShellScriptBin "i3-control-center" ''
    set -euo pipefail
    choice=$(printf '%s\n' "Audio" "Network" "Displays" "GTK settings" | ${getExe pkgs.rofi} -dmenu -i -p "Control center" || true)
    case "$choice" in
      Audio) exec pavucontrol ;;
      Network) exec nm-connection-editor ;;
      Displays) exec arandr ;;
      "GTK settings") exec lxappearance ;;
    esac
  '';

  # Mod+R cycles the focused column between 1/4, 1/2, 3/4 and fullscreen
  # (the same idea as niri's column-width cycle).
  i3CycleWidth = pkgs.writeShellScriptBin "i3-cycle-width" ''
    set -euo pipefail

    I3MSG="${pkgs.i3}/bin/i3-msg"
    JQ="${getExe pkgs.jq}"

    # Focused window: content width and fullscreen state.  The workspace
    # width is the reference for the fractions.
    read -r width fullscreen < <(
      $I3MSG -t get_tree | $JQ -r '
        [.. | objects
          | select((.focused // false) and ((.window // 0) != 0))
          | "\(.rect.width) \(.fullscreen_mode // 0)"]
        | first // "0 0"'
    )
    workspace_width=$(
      $I3MSG -t get_workspaces | $JQ -r '[.[] | select(.focused) | .rect.width] | first // 0'
    )

    [ "$width" -gt 0 ] 2>/dev/null || exit 0
    [ "$workspace_width" -gt 0 ] 2>/dev/null || exit 0

    # Fullscreen is the last step; the next press goes back to 1/4.
    if [ "$fullscreen" -ne 0 ]; then
      $I3MSG fullscreen disable
      $I3MSG resize set width 25 ppt
      exit 0
    fi

    percent=$(( width * 100 / workspace_width ))
    if [ "$percent" -lt 37 ]; then
      $I3MSG resize set width 50 ppt
    elif [ "$percent" -lt 62 ]; then
      $I3MSG resize set width 75 ppt
    elif [ "$percent" -lt 87 ]; then
      $I3MSG fullscreen enable
    else
      $I3MSG resize set width 25 ppt
    fi
  '';

  i3Screenshot = pkgs.writeShellScriptBin "i3-screenshot" ''
    set -euo pipefail
    mode="''${1:-region}"
    case "$mode" in
      region) maim -s | xclip -selection clipboard -t image/png ;;
      full) maim | xclip -selection clipboard -t image/png ;;
      window) maim -i "$(xdotool getactivewindow)" | xclip -selection clipboard -t image/png ;;
      *) echo "usage: i3-screenshot region|full|window" >&2; exit 1 ;;
    esac
  '';

  i3Wallpaper = pkgs.writeShellScriptBin "i3-wallpaper" ''
    if [ -f "$HOME/Pictures/backgroundPERCHANCE.png" ]; then
      exec ${getExe pkgs.feh} --bg-fill "$HOME/Pictures/backgroundPERCHANCE.png"
    else
      exec ${pkgs.xsetroot}/bin/xsetroot -solid "#1e1e2e"
    fi
  '';
in
{
  # -------------------------------------------------------------------
  # X server + light tiling WM offered as an extra greetd/tuigreet session
  # -------------------------------------------------------------------
  services.xserver = {
    enable = true;
    xkb.layout = "pl";

    windowManager.i3 = {
      enable = true;
      # Plain i3 config, kept next to the niri config in this repo.
      configFile = ./i3/config;
      # Run before i3: merge both monitors into the single "WIDE" monitor.
      # Deliberately not a store path: the session then picks up the
      # current /run/current-system version on every login, so tweaking
      # this script does not require restarting greetd or rebooting.
      extraSessionCommands = ''
        xrandr-wide || true

        # This is an X11 session, so drop the Wayland hints exported by
        # the user profile; otherwise Firefox/Chromium try Wayland first.
        export XDG_SESSION_TYPE=x11
        export XDG_CURRENT_DESKTOP=i3
        unset WAYLAND_DISPLAY MOZ_ENABLE_WAYLAND NIXOS_OZONE_WL
      '';
      extraPackages = [
        xrandrWide
        i3PowerMenu
        i3ControlCenter
        i3CycleWidth
        i3Screenshot
        i3Wallpaper
      ] ++ (with pkgs; [
        dmenu
        i3status
        rofi
        dunst
        clipmenu
        maim
        slop
        xclip
        xdotool
        lxappearance
        arandr
        networkmanagerapplet
        pavucontrol
        feh
        xsetroot
        xrandr
      ]);
    };

    # tuigreet starts X11 sessions with `startx`; make sure xinit exists.
    displayManager.startx.enable = true;
  };

  # Match the niri input configuration as closely as X11 allows.
  services.libinput = {
    enable = true;
    touchpad = {
      tapping = true;
      naturalScrolling = true;
    };
    mouse.accelSpeed = "0";
  };

  environment.etc."i3status.conf".text = ''
    general {
        colors = true
        interval = 5
        output_format = "i3bar"
    }

    order += "cpu_usage"
    order += "memory"
    order += "load"
    order += "disk /"
    order += "tztime local"

    cpu_usage { format = "CPU %usage" }
    memory { format = "RAM %used" }
    load { format = "Load %1min" }
    disk "/" { format = "Disk %avail" }
    tztime local { format = "%Y-%m-%d %H:%M:%S" }
  '';
}
