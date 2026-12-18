# LLM Context

This file maintains the current state of the ndots project for LLM assistants. Update it when making significant changes.

## Goal

Declarative NixOS + nix-darwin configuration with self-hosted services, monitoring, and mesh VPN. All managed via flakes, deployed with `just`. Modules are reusable and documented for external consumers.

## Constraints & Preferences

- **Ponytail mode** (lazy senior dev) - minimal code, no over-engineering
- No clutter comments (no `---` dividers, no ASCII art), comments explain why not what
- Secrets: `office.yaml` for office machines, `server.yaml` for servers
- Sops modules only enable services; hosts declare secrets and wire paths
- Caddy config is imperative (editable on the box, no rebuild)
- `just deploy` auto-detects NixOS vs Darwin; `just deploy <host>` for remote
- Don't commit until tested and verified
- Service ports in 4xxx range to avoid clashes

## Current State

### Done
- Beszel hub on obox, agents on semi/dsd/obox/mach
- FileBrowser Quantum on all NixOS hosts (root, Tailscale-only, sops passwords)
- Stirling PDF on obox (branded "semi.sh PDF", update notifications off)
- Caddy on obox (imperative config)
- naste paste service on obox (server) + all hosts (client via home-manager)
- Syncthing: `.notes` + `.dump` synced across all devices
- Tailscale on all hosts
- Shared virtualisation module (docker system+rootless, podman)
- Opencode config reorganized (default.nix, skills.nix, registry.nix)
- Docs site (MkDocs Material, GitHub Pages, ndots.semi.sh)
- Full module documentation: NixOS, Home, Darwin, Flake modules
- Package documentation: all custom packages documented
- Architecture docs expanded with nix-wire, overlays, packages, justfile, .sops.yaml
- obox services restructured into `hosts/nixos/obox/services/` dir
- obox uses nix-wire `autoImport` for host files + services dir
- Noctalia desktop on mach: Umbriel + shell + Luciole + greetd greeter, keyd hyper chord, PipeWire, gnome-keyring, stylix-themed

### Deferred
- Excalidraw (docker + room server) - deferred, not deployed
- Stirling PDF Google Drive integration - paid feature, not configured

## Architecture Summary

- `flake.nix` → `nix-wire.mkFlake` auto-wires modules + hosts from directories
- `modules/nixos/` → `nixosModules.*` (default, beszel, filebrowser, virtualisation, tailscale, intel, stylix, hardware, hyprland, noctalia, juspay, minecraft)
- `modules/home/` → `homeModules.*` (default, shell, editor, ai, browser, terminal, hyprland, noctalia, darwin, stylix, + standalone modules)
- `modules/darwin/` → `darwinModules.*` (default, settings, yabai, brew, stylix, sharedModules)
- `modules/flake/nix/` → `flakeModules.nix` (nix package, gc, registry, caches)
- `packages/` → auto-discovered, exposed via overlay as `pkgs.<name>`
- `overlays/` → composes packages.nix + llm-agents overlay
- `hosts/nixos/<name>/` → `nixosConfigurations.<name>` (auto-set hostname)
- `hosts/darwin/<name>/` → `darwinConfigurations.<name>`
- `hosts/home/<user>.nix` → `homeConfigurations.<user>`
- `parts/` → Flake-Parts (treefmt, devShells, pre-commit, disko schemas)
- `config.nix` → shared user + builder data (plain nix, not a module)

## Key Gotchas

- `config.users.users.<name>.uid` causes infinite recursion in NixOS eval - use hardcoded 1000
- Syncthing doesn't expand `~` - use `config.home.homeDirectory` for absolute paths
- Stirling PDF env-based admin only works on first boot with empty DB
- Beszel agent needs to run as user for rootless Docker (0700 on `/run/user/<uid>/`)
- AMD GPU bug: SKIP_GPU=true on mach (beszel issue #1799)
- cachyos kernel drv has three outputs (`out`, `dev`, `modules`) - pre-seeding only out+dev still rebuilds the whole kernel
- Substituters only apply once the generation adding them is switched in - seed with `nix copy --from` for the deploying generation
- `podman.dockerSocket.enable` conflicts with `docker.enable`
- `oci-containers` defaults to podman if both enabled - set `backend = "docker"` to force
- Excalidraw `REACT_APP_BACKEND_V2_WS_BASE_URL` is browser-side - must be public URL
- FileBrowser Quantum indexing `/` can fail if DB is corrupt - clear `/var/lib/filebrowser-quantum/*`
- obox does NOT import `nixosModules.default` (server, skips stylix/home-default/cachy kernel)
- ISO forces `nvix.variant = "bare"` and disables android module (scrcpy fails on aarch64)
- `nix-wire` auto-sets `networking.hostName` from the host directory name
- The `hm` shorthand is created via `mkAliasOptionModule` per-host
- opencode-vim overlay patches stale node_modules hashes + relaxes bun version check
- naste modules must use `let` bindings inside `config`, not at module top level (flake-parts recursion)
- naste module `package` option defaults via `withPackages` wrapper - no overlay needed by consumers
- naste sops secrets need `group` + `mode` set so the service user can read them
- `ProtectSystem = "strict"` in systemd blocks sops-nix secret reads from `/run/secrets/`
- After deploying naste secrets, relogin to load `PASTE_USER_FILE`/`PASTE_PASS_FILE` session vars
- naste metadata is per-scope (`metadata/public/`, `metadata/private/`) - same slug can exist in both
