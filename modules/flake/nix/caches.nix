# Binary-cache wiring for every host. The canonical url+key inventory is
# the literal nixConfig block in flake.nix (nix rejects non-literal values
# there, so it has to live in that file); this module reads it back and
# renders it two ways: plain hosts list the caches as substituters, hosts
# that can run ncro point nix at a local proxy (localhost:8080) that races
# every upstream in parallel instead. ncro is the default; whether a host
# can run it is decided by the platform modules importing the ncro module
# or not.
{
  config,
  lib,
  flake,
  ...
}:
let
  # flake.nix's nixConfig carries the canonical literal url+key inventory
  # (nix rejects non-literal values there, and getFlake strips the attr off
  # the flake self) - read it back by importing the file itself; inputs and
  # outputs stay thunks, only nixConfig is forced
  flakeFile = import (flake + "/flake.nix");
  urls = flakeFile.nixConfig.extra-substituters;
  keys = flakeFile.nixConfig.extra-trusted-public-keys;

  # ncro tie-breakers when two upstreams race within 10% latency (lower
  # wins); unmapped caches default to 20
  priorities = {
    "https://cache.nixos.org/" = 10;
    "https://nvix.cachix.org" = 10; # ours - win ties over third-party caches
    "https://nija.cachix.org" = 10;
    "https://nix-community.cachix.org" = 15;
    "https://cache.numtide.com" = 20;
    "https://hyprland.cachix.org" = 30;
    "https://cache.lantian.pub/lantian" = 40;
    # manic-systems org cache: serves ncro (and their other tools), so hosts
    # skip its Rust compile entirely
    "https://cache.manic.systems" = 30;
  };

  # zipListsWith truncates silently on drift, so the length assert is the
  # loud version: every url needs its signing key one line away in
  # flake.nix
  caches =
    assert lib.assertMsg (builtins.length urls == builtins.length keys)
      "caches.nix: flake.nix nixConfig extra-substituters and extra-trusted-public-keys have drifted (lengths differ)";
    lib.zipListsWith (url: key: {
      inherit url key;
      priority = priorities.${url} or 20;
    }) urls keys;

  # ncro-only: the noctalia module appends this to nix.settings on noctalia
  # hosts, but ncro hosts mkForce the substituter list away - carry it as an
  # upstream there instead (harmless extra racer elsewhere)
  noctalia = {
    url = "https://noctalia.cachix.org";
    key = "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4=";
    priority = 30;
  };

  # services.ncro.port default - loopback, v4 and v6
  ncroUrl = "http://localhost:8080";
  # the platform ncro module ships with nixosModules.default /
  # darwinModules.default; the minimal module paths (cloud.nix hosts,
  # anywhere, the installer ISO, standalone home configs) do not carry it,
  # and mkIf cannot guard an option that does not exist - so services.ncro
  # is configured in the platform modules, not here. This check keeps those
  # hosts on the plain substituter chain.
  ncroActive = config.ndots.cache.ncro.enable && config ? services && config.services ? ncro;
in
{
  options.ndots.cache.ncro = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "local ncro proxy as the sole substituter, racing every upstream cache in parallel. Default on for every host that carries the platform ncro module (nixosModules.default / darwinModules.default consumers); the minimal module paths (installer ISO, cloud.nix hosts, standalone home configs) stay on the plain chain either way. obox caveat: naste-server already owns :8080 there - move services.ncro.port before enabling on that host.";
    };

    # consumed by the platform modules, which own services.ncro
    settings = lib.mkOption {
      type = lib.types.attrs;
      readOnly = true;
      description = "ncro service settings: upstreams derived from the canonical cache inventory";
      default = {
        upstreams = map (c: {
          inherit (c) url priority;
          public_key = c.key;
        }) (caches ++ [ noctalia ]);
        # last resort when every upstream is down; outside routing,
        # filters and health probing
        fallback_cache = {
          enabled = true;
          url = "https://cache.nixos.org";
          public_key = "hydra.nixos.org-1:CNHJZBh9K4tP3EKF6FkkgeVYsS3ohTl+oS0Qa8bezVs=";
        };
      };
    };
  };

  config.nix.settings = lib.mkMerge [
    {
      substituters = urls;
      trusted-substituters = urls;
      trusted-public-keys = keys;
    }
    # ncro fronts every cache above, so direct entries would only duplicate
    # its misses; mkForce also discards the hyprland/noctalia modules' plain
    # appends
    (lib.mkIf ncroActive { substituters = lib.mkForce [ ncroUrl ]; })
  ];
}
