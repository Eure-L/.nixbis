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
    # Enables the use of VScode remotly onto the nix server.
    (fetchTarball {
      url = "https://github.com/nix-community/nixos-vscode-server/tarball/e8aac40ed8d76486859741b1608badeca3475943";
      sha256 = "sha256:1z4ssjbv39pr28qzcy9k6j9ycvgxxzdvd7xvyvcsblz9hnws745w";
    })
  ];
  programs.nix-ld.enable = true;
  services.vscode-server.enable = true;

}
