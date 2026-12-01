{ config, pkgs, ... }:

{
  # Never exposed publicly
  services.openssh = {
    enable = true;
    openFirewall = false; # port 22 is reachable only through the tailnet
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };
}
