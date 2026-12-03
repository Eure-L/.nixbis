{ config, pkgs, ... }:

{
  nix = {
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  system.autoUpgrade = {
    enable = true;
    dates = "weekly";          
    allowReboot = false;       
    persistent = true;
  };

  # firmware updates
  services.fwupd.enable = true; 

  services.smartd = {
    enable = true;
    autodetect = true;   # monitor all disks, log to journal
    devices = [ { device = "/dev/sda"; } ];
  };
}