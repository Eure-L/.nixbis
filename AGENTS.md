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
- `programs.nix-ld` (in `packages.nix`) lets precompiled/downloaded binaries run; if one fails on a missing library, add it to its `libraries` list.
- Scratch scripts live in `~/.local/bin` (enabled via `environment.localBinInPath` in `shell.nix`) — intentionally NOT versioned in this repo; stable scripts get promoted to `scripts.nix`.
- `fusermount3` must be called by name (it resolves to the setuid wrapper in `/run/wrappers/bin`); pinning it to a store path yields a non-setuid binary that cannot unmount FUSE mounts.
- Nix GC runs weekly and keeps generations only 30 days — don't rely on old generations for rollback.
