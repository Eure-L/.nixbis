{ config, pkgs, ... }:

{
  imports =
    [
    ./configuration.nix
    ./packages.nix
    ./shell.nix
    ./firefox.nix
    ./tailscale.nix
    ./openssh.nix
    ./dns.nix
    ./printing.nix
    ];
}
