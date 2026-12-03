{ config, pkgs, ... }:

{

  environment.systemPackages = with pkgs; [

    # Utils
    firefox
    git
    htop
    libreoffice
    tmux
    tree
    usbutils
    smartmontools
    fastfetch
    fprintd
    ncdu
    sshfs
    pciutils
    kdePackages.partitionmanager
    kdePackages.krdc

    # IDEs
    vim
    vscodium
  ];

  environment.sessionVariables = {
    XDG_DATA_DIRS = [
      "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}"
      "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
    ];
  };

  # programs.nix-ld = {
  #   enable = true;
  #   libraries = with pkgs; [
  #     stdenv.cc.cc.lib
  #     zlib
  #     zstd
  #     openssl
  #     libxml2
  #     glib
  #     gtk3
  #     nss
  #     nspr
  #     atk
  #     cups
  #     dbus
  #     libdrm
  #     libxkbcommon
  #     mesa
  #     alsa-lib
  #     expat
  #     libX11
  #     libXcomposite
  #     libXdamage
  #     libXext
  #     libXfixes
  #     libXrandr
  #     libXtst
  #     libxcb
  #     cairo
  #     pango
  #     gdk-pixbuf
  #     libgbm
  #     libglvnd
  #   ];
  # };
}


