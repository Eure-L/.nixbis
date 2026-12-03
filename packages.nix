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
}


