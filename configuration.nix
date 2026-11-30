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
}