{ config, lib, pkgs, ... }:

{
  # ------------------------------------------------------------------
  # Local filtering resolver: the system resolver. Every application
  # queries blocky via /etc/resolv.conf (127.0.0.1). Blocklist
  # downloads, refreshes and hot reloads are handled natively by blocky
  # (cached in /var/lib/blocky, so a failed refresh keeps the previous
  # list).
  # ------------------------------------------------------------------
  services.blocky = {
    enable = true;
    settings = {
      # Localhost only.
      ports.dns = [ "127.0.0.1:53" ];

      # Encrypted (DoH), no-filtering upstreams reachable from France.
      # All filtering happens locally in the denylists below, so the
      # ISP can neither see nor tamper with DNS lookups.
      upstreams.groups.default = [
        "https://dns.sb/dns-query"
        "https://cloudflare-dns.com/dns-query"
      ];

      # Plain-IP bootstrap used to resolve the DoH hostnames above.
      bootstrapDns = [
        "tcp+udp:1.1.1.1"
        "tcp+udp:8.8.8.8"
      ];

      blocking = {
        denylists.blocked = [
          # Ads, trackers, malware and phishing. Curated, low false positives.
          "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/wildcard/light-onlydomains.txt"
          # Extra phishing domains (PhishTank, OpenPhish, CERT.PL, ...).
          "https://phishing.army/download/phishing_army_blocklist.txt"
          "https://blocklistproject.github.io/Lists/porn.txt"
          "https://raw.githubusercontent.com/StevenBlack/hosts/master/hosts"
        ];
        clientGroupsBlock.default = [ "blocked" ];
        # Blocked domains simply don't exist instead of returning 0.0.0.0.
        blockType = "nxDomain";
        loading = {
          # Self-heal reasonably fast if a download fails (e.g. flaky
          # wifi at boot): a shorter period means less time running with
          # a stale/missing list.
          refreshPeriod = "4h";
          downloads = {
            timeout = "120s";
            writeTimeout = "120s";
          };
        };
      };
      # journal, reviewable remotely:  journalctl -u blocky
      queryLog.type = "console";
    };
  };

  systemd.services.blocky = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };

  # ------------------------------------------------------------------
  # System resolver: blocky, directly. /etc/resolv.conf is written by
  # NixOS with 127.0.0.1 and every application queries blocky — no
  # systemd-resolved, no per-link DNS for NetworkManager to register,
  # same behaviour on every network.
  # ------------------------------------------------------------------
  networking.nameservers = [ "127.0.0.1" ];

  # NetworkManager must never write the ISP's DHCP-provided DNS into /etc/resolv.conf — that would bypass all filtering.
  networking.networkmanager.dns = lib.mkForce "none";
}
