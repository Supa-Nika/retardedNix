{ config, pkgs, lib, username, ... }:

let
  #qemuFresh = import ../../pkgs/qemu-fresh.nix { inherit pkgs; }; 
in
{
  imports = [
    ./hardware-configuration.nix

    # shared by every machine
    ../../modules/common/base.nix
    ../../modules/common/packages.nix
    # ZeroTier disabled in favour of Tailscale
    # ../../modules/common/zerotier.nix
    ../../modules/common/tailscale.nix

    # desktop-specific
    ../../modules/desktop/boot.nix
    ../../modules/desktop/amdgpu.nix
    ../../modules/desktop/desktop.nix
    ../../modules/desktop/x11.nix
    ../../modules/desktop/gaming.nix
    ../../modules/desktop/obs.nix
    ../../modules/desktop/networking.nix
    ../../modules/desktop/streamDeck.nix
    ../../modules/desktop/waydroid.nix
    ../../modules/desktop/audio-share.nix
    ../../modules/desktop/nix-store.nix
  ];

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [ "wheel" "networkmanager" "video" "audio" "input" "dialout" "uucp" "i2c" "render" "adbusers" "libvirtd" "kvm" "vboxusers" ];
    shell = pkgs.bash;
  };

  # virtualisation.virtualbox.host.enable = true;
  # virtualisation.virtualbox.host.enableExtensionPack = false;

  environment.systemPackages = with pkgs; [
    msedit
    kitty
    wl-clipboard
    grim
    slurp
    swappy
    brightnessctl
    playerctl
    xdg-utils
    xwayland-satellite
    #vscode
    vscodium
    audacity
    kdePackages.gwenview
    kdePackages.kolourpaint
    kdePackages.ark
    unrar
    arduino-cli
    gcc
    clang
    cmake
    ninja
    gnumake
    pkg-config
    gdb
    clang-tools
    nirius
    yt-dlp
    ffmpeg
    perl
    beammp-launcher
    steam-run
    pavucontrol
    jdk25
    awww
    android-tools
    v4l-utils
    pulseaudio
    ydotool
    xwayland
    parted
    xorriso
    #qemuFresh # remember to update later when nixpkgs catches up
    piper
    kdePackages.kdeconnect-kde
    scrcpy
    dotnet-sdk_10
    virtualboxKvm
    # gnome-boxes
    wl-gammarelay-rs
  ];


  services.ollama = {
    enable = true;
    package = pkgs.ollama-rocm;   # AMD
    environmentVariables = {
      OLLAMA_CONTEXT_LENGTH = "32768";
    };
  };

  services.hardware.openrgb = {
    enable = true;
    package = pkgs.openrgb-with-all-plugins;
  };

  nixpkgs.config.allowInsecurePredicate = pkg:
    builtins.elem (lib.getName pkg) [ "clion" "rider" "ventoy" ];

  security.rtkit.enable = true;


  services.keyd = {
    enable = true;
    keyboards.sidebutton = {
      ids = [ "1038:183c" ];
      settings.main = {
        f1 = "overloadt(alt, f1, 200)";
      };
    };
  };

  fonts.packages = [ pkgs.noto-fonts-cjk-sans ];

  # programs.virt-manager.enable = true;

  # virtualisation.spiceUSBRedirection.enable = true;
  # virtualisation.libvirtd = {
  #   enable = true;
  # };

  services.flatpak = {
    enable = true;

    remotes = [{
      name = "flathub";
      location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
    }];

    packages = [
      "com.github.tchx84.Flatseal"
      "com.google.AndroidStudio"
      "com.usebottles.bottles"
      "dev.vencord.Vesktop"
      "org.vinegarhq.Sober"
      "it.mijorus.gearlever"
      "net.davidotek.pupgui2"
      "ai.lmstudio.lm-studio"
    ];

    update.onActivation = true;
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };

    overrides."dev.vencord.Vesktop".Context.filesystems = [ "home" ];
  };

  programs.appimage.enable = true;
  programs.appimage.binfmt = true;

  services.streamdeck-handler.enable = true;

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      glibc
      libGL
      libGLU
      vulkan-loader
      libx11
      libxext
      libxrender
      libxi
      libxcursor
      libxrandr
      libxcb
      fontconfig
      freetype
      glib
      ocl-icd
    ];
  };

  services.udev.packages = [ 
    pkgs.platformio-core
    pkgs.openocd
  ];

  services.udev.extraRules = ''
    KERNEL=="ttyUSB[0-9]*", MODE="0666", GROUP="dialout"
    KERNEL=="ttyACM[0-9]*", MODE="0666", GROUP="dialout"
    
    SUBSYSTEM=="usb", ATTRS{idVendor}=="1038", MODE="0660", GROUP="input"
    KERNEL=="hidraw*", ATTRS{idVendor}=="1038", MODE="0660", GROUP="input"
  '';

  services.udisks2.enable = true;

  nixpkgs.config.android_sdk.accept_license = true;

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.ratbagd.enable = true;

  services.audio-share.enable = true;


  services.tardbot = {
    enable = true;
    environmentFile = "/etc/tardbot.env"; # Path to file containing DISCORD_TOKEN=...
    modules = [ "music" "general" "r34" "vcmanager" "tardAI"];

    # Optional extra settings / environment variables
    settings = {
      INTERLEAVE_MODE = "spread";
      YTDLP_CLIENTS = "visionos";
      TEMP_VC_CATEGORY_ID = "1454932444825260262";
      VC_COMMAND_COOLDOWN = "10";
    };
  };

  systemd.user.services.wl-gammarelay-rs = {
    enable = true;
    description = "wl-gammarelay-rs";
    # wlr-gamma-control is a Wayland protocol, so follow niri's unit rather
    # than graphical-session.target: the systemd --user manager can outlive
    # a session switch (a stale closing X11 session keeps it alive), leaving
    # graphical-session.target active from the i3 login and never retrying
    # this unit when niri comes back.  niri.service starts with every niri
    # session, so the daemon starts there and stops with the compositor,
    # and it never runs in the X11/i3 session.
    wantedBy = [ "niri.service" ];
    partOf   = [ "niri.service" ];
    after    = [ "niri.service" ];
    serviceConfig = {
      ExecStart = "${pkgs.wl-gammarelay-rs}/bin/wl-gammarelay-rs run";
      Restart = "on-failure";
    };
  };

  system.stateVersion = "26.05";
}