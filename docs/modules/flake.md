# Flake Modules

Flake-level modules live in `modules/flake/`. These configure nix itself (the package, gc, registry, caches) and are shared across NixOS, Darwin, and standalone home-manager.

## Available Modules

| Module | Flake output | Description |
|---|---|---|
| [nix](#nix) | `flakeModules.nix` | Nix settings: latest nix, GC, registry, substituters |

## nix

Auto-imported directory (`modules/flake/nix/`). Exposed as `flake.flakeModules.nix`, imported by the NixOS `default.nix`, Darwin `default.nix`, and the `home-only.nix` home module.

### nix.nix

Core nix daemon configuration:

| Setting | Value | Purpose |
|---|---|---|
| `nix.package` | `nixVersions.latest` (forced) | Always use latest nix |
| `nix.gc.automatic` | `true` | Auto GC |
| `nix.gc.options` | `--delete-older-than 30d` | Keep 30 days |
| `nix.nixPath` | nixpkgs + nixpkgs-stable | Enables `nix-shell -p` |
| `nix.registry` | nixpkgs + nixpkgs-stable pinned | `nix shell` uses pinned flakes |
| `nix.settings.warn-dirty` | `false` | No warning on dirty git |
| `nix.settings.accept-flake-config` | `true` | Flake `nixConfig` applies without the y/N prompt (incl. value changes) |
| `nix.settings.flake-registry` | empty | Nullify registry for purity |
| `nix.settings.trusted-users` | `@wheel` (Linux) | Trust wheel group |

Darwin-specific: `extra-platforms = "aarch64-darwin x86_64-darwin"` (Rosetta).

### caches.nix

Binary-cache configuration - tells nix to pull pre-built binaries from these caches instead of compiling from source. The canonical inventory (url + signing-key pairs) lives as the **literal `nixConfig` lists in `flake.nix`** (nix rejects non-literal values there); `caches.nix` imports the file back, length-asserts the two lists against each other, and derives everything else from them:

- **plain hosts**: the inventory becomes `nix.settings.substituters` + `trusted-public-keys`
- **hosts with the platform ncro module**: nix points at a local [ncro](https://github.com/manic-systems/ncro) proxy on `http://localhost:8080` that races every upstream in parallel (EMA latency tracking, health probing, SQLite route cache), with per-cache priorities as latency tie-breakers and `cache.nixos.org` as the last-resort fallback

| Cache | Signer | ncro priority |
|---|---|---|
| `cache.nixos.org` | hydra.nixos.org | 10 |
| `nvix.cachix.org` / `nija.cachix.org` | ours | 10 |
| `nix-community.cachix.org` | nix-community | 15 |
| `cache.numtide.com` | numtide | 20 |
| `hyprland.cachix.org` | hyprland | 30 |
| `cache.lantian.pub/lantian` | lantian | 40 |

Removed caches, with dates and reasons, are recorded in `flake.nix` next to the lists: `cache.nixos.asia` (2026-10-31, TCP timeouts) and `cache.xinux.uz` (2026-12-30, flaky zone DNS). A dead cache in the chain hard-errors every narinfo lookup - the failure class ncro's health probing isolates once deployed.

**ncro** (`ndots.cache.ncro.enable`, default `true`):

On for every host importing `nixosModules.default` / `darwinModules.default` (mach, dsd, semi, virt-\*, jp-mbp). The minimal module paths - the installer ISO, `cloud.nix` hosts (obox/bbox), `anywhere`, and standalone home configs - do not carry the ncro module, so a module-presence check keeps them on the plain chain (the ISO keeps the full cache list, which is what an installer wants). obox caveat: naste-server already owns `:8080` - move `services.ncro.port` before enabling there. Linux gets socket activation (systemd holds `:8080` from boot, so the generation that flips the substituters can rely on it); darwin runs it as a launchd daemon under `_ncro` with `logging.level = "warn"` (nothing rotates its log file).

**Usage:**

Imported automatically with `nixosModules.default` / `darwinModules.default`. Standalone home-manager hosts get it via `homeModules.home-only` or `homeModules.wsl`, or by importing `flake.flakeModules.nix` directly - there is no system `/etc/nix/nix.conf` in that context, so the settings land in `~/.config/nix/nix.conf` instead.

```nix
{ flake, ... }: {
  imports = [ flake.flakeModules.nix ];
}
```

!!! tip "Adding a cache"
    Add the url to `extra-substituters` and its signing key to `extra-trusted-public-keys` in `flake.nix`'s `nixConfig` (the lists are length-asserted against each other at eval), and optionally a priority in the map in `caches.nix` (default 20). The fresh-machine bootstrap and every host's substituters derive from that one place.

!!! tip "Fresh machines"
    `nixConfig` applies only when trusted: pass `--accept-flake-config` (or `NIX_CONFIG='accept-flake-config = true'` for tools that do not forward the flag), or answer the one-time prompt. Deployed machines carry `accept-flake-config = true`, so they never ask.
