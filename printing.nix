{
  services.printing.enable = true;

  services.avahi = {
    enable = true;
    nssmdns4 = true;                        # resolve printer.local
    openFirewall = true;                    # mDNS on 5353/udp (LAN only)
  };

  services.ipp-usb.enable = true; 
}