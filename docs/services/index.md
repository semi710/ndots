# Services

On the next switch, `obox`, `mach`, `dsd` and `semi` retire FileBrowser
Quantum. The one-time `retire-legacy-state` unit deletes its local database
and settings in `/var/lib/filebrowser-quantum`, not the directories it served.
DriveHost on `obox` provides read-only access to one configured subtree only.

Self-hosted services running across the NixOS fleet. All services are Tailscale-only unless explicitly exposed via Caddy on obox.

| Service | Host | Access | Module |
|---------|------|--------|--------|
| [Beszel](beszel.md) | obox (hub) + all (agents) | Tailscale | `modules/nixos/beszel.nix` |
| [Stirling PDF](stirling-pdf.md) | obox | Caddy (public) | NixOS native |
| [Caddy](caddy.md) | obox | Public (80/443) | NixOS native |
| [naste](naste.md) | obox (server) + all (client) | Caddy (public) | `hosts/nixos/obox/services/naste.nix` |
| [Syncthing](syncthing.md) | All devices | Tailscale | `modules/home/syncthing.nix` |
| [Tailscale](tailscale.md) | All hosts | - | `modules/nixos/tailscale.nix` |
| [Docker & Podman](docker.md) | obox, semi, dsd, mach | - | `modules/nixos/virtualisation.nix` |
