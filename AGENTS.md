# AGENTS.md

Supplementary NixOS modules for this machine — not a standalone, flake, or home-manager config.

## Wiring (easy to get wrong)

- The real system config is `/etc/nixos/configuration.nix` (**not in this repo**). It imports `/home/agnes/.nixbis/home.nix` by absolute path — the repo must stay at `~/.nixbis`
- `home.nix` is the module entrypoint (it imports the other files). Despite the name, it uses plain NixOS system options, not home-manager.
- Naming traps: this repo's `configuration.nix` only holds Nix GC settings; the machine's actual config (bootloader, Plasma, user `eurel`, `hardware-configuration.nix`) lives in `/etc/nixos/`.
- `bashfuns.sh` is plain bash pulled in via `builtins.readFile` into `programs.bash.interactiveShellInit` — edits only take effect after a rebuild. It holds interactive shell functions only; PATH appends belong in `environment.sessionVariables.PATH` (`shell.nix`).
- `shell.nix` owns bash config (aliases, prompt, functions) and PATH session variables.
- On this NixOS (26.05), `environment.sessionVariables.PATH` **appends** to the profile-derived PATH — it does not replace it.
- VSCodium extensions are managed in `vscodium.nix` (`vscode-with-extensions` wrap), not in `packages.nix`.

## Commands

- Cheap syntax check of one module: `nix-instantiate --parse <file>.nix`
- Build without activating: `sudo nixos-rebuild build` (works from any directory; it reads `/etc/nixos`)
- Apply changes: `sudo nixos-rebuild switch` (or `test` to activate without creating a boot entry)
- No flakes, lockfile, CI, or formatter. Flakes are enabled system-wide but unused here — don't add flake tooling.

## Firefox (`firefox.nix`)

- Firefox is managed via `programs.firefox.policies` in `firefox.nix`. Verify deployment in `/etc/firefox/policies/policies.json`, or in-browser via `about:support` ("Enterprise Policies").
- `ExtensionSettings."*".installation_mode = "blocked"` blocks every add-on not explicitly listed — a wrong extension ID means the add-on is silently *blocked*, not installed. Keys must be the exact add-on ID from the XPI's `manifest.json` (`gecko.id`), not the vendor's email or AMO slug; note that `unzip`/`python3` are not installed (perl's `IO::Uncompress::Unzip` works on `.xpi` files). IDs containing `{...}` must be quoted as Nix attribute names.
- UI/browser language: set `programs.firefox.languagePacks = [ "fr" ]` plus `"intl.locale.requested"` (UI) and `"intl.accept_languages"` (content language) in `policies.Preferences`.
- Scam hardening (both locked prefs in `Preferences`):
  - `"dom.webnotifications.enabled" = false` — sites can't even show the notification permission prompt; kills the fake "Votre PC est infecté" browser pop-up vector (pushed from the browser itself, survives tab close).
  - `"network.proxy.type" = 0` — proxy settings inert and locked ("géré par votre organisation"); blocks the phone-scam walk-through of configuring a manual proxy. She has no legit proxy use; KRDP/Tailscale are system-level and unaffected.
  - Firefox policy prefs only work inside `programs.firefox.policies.Preferences` in `firefox.nix` — placing one anywhere else (e.g. loose in a NixOS module) fails with "The option ... does not exist".

## Printing (`printing.nix`)

- Driverless printing only (CUPS + Avahi + ipp-usb): any IPP/AirPrint-era printer (roughly last 10 years) auto-discovers in Plasma's print settings; no vendor driver downloads, which are themselves a foistware/scam vector. Adding a printer is imperative (System Settings → Printers), printers come and go.
- Discovery uses mDNS (multicast, `.local`, port 5353/udp, firewall opened LAN-only) — it bypasses `/etc/resolv.conf`/blocky **by design**, so DNS filtering does not break printing. This is expected, not a leak.
- Pre-~2013 printers won't work without proprietary drivers (`services.printing.drivers`) — check the model before buying one.

## DNS filtering (`dns.nix`)

This machine (mom's laptop) must filter all DNS — ads, trackers, malware, phishing, porn — with zero user interaction, on any wifi network.

- **Architecture: blocky is the sole resolver.** Apps → `/etc/resolv.conf` (`nameserver 127.0.0.1`, written by NixOS) → blocky on `127.0.0.1:53` → encrypted DoH upstreams (`dns.sb`, `cloudflare-dns.com`). All filtering is local (4 denylists ≈ 1.24M domains), so the ISP can't see or tamper with lookups. Blocked domains return NXDOMAIN (`blockType = "nxDomain"`).
- **Blocky owns everything list-related natively**: downloads, 4h refresh, hot reload, disk cache in `/var/lib/blocky` (a failed refresh keeps the previous list).
- **The boot-ordering override is load-bearing** (`systemd.services.blocky.after = [ "network-online.target" ]`): the NixOS module only has `wants` (which orders nothing), so without this, blocky races the wifi at boot, all denylist downloads fail, and it runs **unfiltered** until the next refresh. Expect blocky (and first DNS lookups) to start a few seconds after boot, once wifi associates — intentional.
- **Three programs could own resolv.conf; all but NixOS are muzzled on purpose. Do not re-enable any of them:**
  - `services.resolved` must stay **disabled** — with it, NetworkManager registers the ISP's DHCP DNS per-link and apps bypass blocky.
  - `networking.networkmanager.dns = lib.mkForce "none"` — NM must never write resolv.conf. (`dns=none` does NOT stop NM registering per-link DNS with resolved — that's why resolved had to go, not just NM's dns setting.)
  - `services.tailscale.extraSetFlags = [ "--accept-dns=false" ]` (`tailscale.nix`) — with resolved and NM DNS management both gone, tailscaled takes over resolv.conf in "direct" mode and writes MagicDNS (`100.100.100.100`) in as primary, making DNS depend on tailscaled being up. `CorpDNS: false` is now persisted; never use 100.100.100.100 as a future AdGuard address.
- Firefox DoH is locked off in `firefox.nix` (`DNSOverHTTPS = { Enabled = false; Locked = true; }`) — otherwise Firefox bypasses local filtering entirely.
- **Verify** (also after any rebuild touching DNS): `cat /etc/resolv.conf` (only `127.0.0.1`), `tailscale debug prefs | grep CorpDNS` (`false`), `journalctl -u blocky -b | grep 'group import finished'` (4 lists, no "Can't download file"), `host pornhub.com` → NXDOMAIN, `host wikipedia.org` → resolves.
- **Diagnostics history — do not reintroduce:** stale openresolv registrations live in `/run/resolvconf` (tmpfs) and survive rebuilds/rollbacks; cleared by reboot or `sudo resolvconf -d tailscaled`. "network is unreachable" errors from blocky in the ~30–60s after a switch/reboot are transient (wifi reassociation) — not breakage, don't roll back for them.
- Known accepted limitation: captive-portal wifi may be hard to use (DoH blocked before login).
- Future plan: an AdGuard Home server on the tailnet — when it exists, add its real tailnet IP to blocky's `upstreams.groups.default` (never 100.100.100.100).

## Remote access (`tailscale.nix`, `openssh.nix` + Plasma Remote Desktop)

### KRDP — Plasma's built-in Remote Desktop (primary remote control)

- `krdpserver` ships with `services.desktopManager.plasma6` — nothing to add in Nix. Everything is configured imperatively in System Settings → Remote Desktop: credentials (KWallet), port 3389, quality. The KCM runs it as the systemd user unit `app-org.kde.krdpserver.service`, autostarts it at login, pre-authorizes it in the portal PermissionStore (no consent dialog on connect) and generates a self-signed TLS cert.
- Needs a logged-in Plasma session (SDDM autologin on mom's laptop). Diagnose with `journalctl --user -u app-org.kde.krdpserver.service`.
- **Needs the machine's VAAPI driver** (`hardware.graphics.extraPackages = [ pkgs.intel-media-driver ]` in `/etc/nixos`, not this repo): without it krdpserver falls back to libx264 software encoding, which some clients decode as a white/black screen (KDE bug 526931).
- **Client quirk (FreeRDP ≥ 3.27 regression, FreeRDP#13019):** KRDC/Remmina/xfreerdp silently discard video frames smaller than the client's surface — in KRDC, set the connection resolution to exactly the server's screen size (1920×1080), or you get working mouse/keyboard over a white screen.
- Connect over the tailnet with `kdePackages.krdc` (client-side package; not installed by default).


### Tailscale / SSH

- Tailscale mesh VPN in `tailscale.nix`; `tailscale0` is a trusted firewall interface, so SSH/KRDP (port 3389) are reachable by tailnet peers only — `services.openssh.openFirewall` stays `false` on purpose.
- First-join / one-off imperative steps (not in this repo): `sudo tailscale up --ssh --hostname=...` + disable node key expiry in the Tailscale admin console; the user's SSH `authorizedKeys` belong in `/etc/nixos`.

## Gotchas

- Unfree is allowed globally (`nixpkgs.config.allowUnfree` in `/etc/nixos/configuration.nix`) — the JetBrains IDEs and VSCodium extensions need it; no per-module setting required.
- `programs.nix-ld` (in `packages.nix`) is **commented out on purpose** — scam hardening: downloaded executables fail on missing libs instead of running. If a legit precompiled binary is ever needed, re-enable it and the full `libraries` list is preserved in the comments.
- Scratch scripts live in `~/.local/bin` (enabled via `environment.localBinInPath` in `shell.nix`) — intentionally NOT versioned in this repo; stable scripts get promoted to `scripts.nix`.
- `fusermount3` must be called by name (it resolves to the setuid wrapper in `/run/wrappers/bin`); pinning it to a store path yields a non-setuid binary that cannot unmount FUSE mounts.

## Maintenance (`configuration.nix`)

- `system.autoUpgrade` runs weekly (persistent timer, catches up across shutdowns, **no reboot** — a reboot is never triggered automatically) plus `services.fwupd` for firmware updates. Mom never has to do anything.
- `services.smartd` monitors all disks (DEVICESCAN via `autodetect`) and logs **to the journal only** — there is no mail alerting; the maintainer is the alert channel. Check during maintenance visits: `sudo smartctl -H /dev/sda` (`PASSED`), `journalctl -t smartd -b`, and `sudo smartctl -t short /dev/sda` for a self-test. The disk is a PNY CS900 240GB SSD (DRAM-less — treat any nonzero `Reallocated_Sector_Ct` as a backup-red-alert).
- `smartmontools` must stay in `packages.nix`: the smartd module ships the daemon binary but does **not** put `smartctl` in PATH.
- **TLP + battery charge thresholds:** TLP is enabled alongside an explicit `services.power-profiles-daemon.enable = false` — Plasma 6 enables PPD by default (`mkDefault true`), and TLP + PPD together **fail the build** (assertion). Tradeoff: the Plasma battery-widget profile slider is gone; TLP's tuning is invisible, which suits this user. Thresholds 70/80 on both Power Bridge batteries preserve the old cells; verify with `cat /sys/class/power_supply/BAT{0,1}/charge_control_end_threshold` → `80`. If a USB wireless mouse dongle ever stutters, suspect TLP's USB autosuspend (`USB_DENYLIST` in settings) before anything else.
- Nix GC runs weekly and keeps generations only 30 days — don't rely on old generations for rollback.
