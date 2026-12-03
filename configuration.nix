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

  # TLP replaces power-profiles-daemon: Plasma 6 enables PPD by default (mkDefault) —  the battery-widget profile slider disappears
  services.power-profiles-daemon.enable = false;

  services.tlp = {
    enable = true;
    settings = {
      # (T460: BAT0 internal, BAT1 swappable). Charge pauses above
      START_CHARGE_THRESH_BAT0 = 70;  STOP_CHARGE_THRESH_BAT0 = 80;
      START_CHARGE_THRESH_BAT1 = 70;  STOP_CHARGE_THRESH_BAT1 = 80;
    };
  };

  services.smartd = {
    enable = true;
    autodetect = true;   # monitor all disks, log to journal
    devices = [ { device = "/dev/sda"; } ];
  };
}
