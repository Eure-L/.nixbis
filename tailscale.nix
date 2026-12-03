{ config, pkgs, ... }:

{
  # Tailscale mesh VPN: this laptop only dials out, it never accepts
  # inbound connections from the public internet.
  services.tailscale.enable = true;

  # Trust the tailnet interface so that services on this machine
  # (SSH, KRDP) are reachable by tailnet peers only.
  networking.firewall.trustedInterfaces = [ config.services.tailscale.interfaceName ];

  services.tailscale.extraSetFlags = [ "--accept-dns=false" ];
}
