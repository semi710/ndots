{
  description = "The Configuration";

  # Fresh-machine bootstrap: a machine with no deployed generation yet runs
  # a stock daemon (cache.nixos.org only), so its very first build would
  # compile every personal package from source. These literal lists make
  # `--accept-flake-config` builds substitute from every cache on the first
  # run; on ncro hosts they append after localhost:8080, so hits still stop
  # at the proxy and only genuine misses pay the extra round trips.
  # nixConfig values must be literals (nix rejects thunks here), so THIS is
  # the canonical url+key inventory: modules/flake/nix/caches.nix reads it
  # back via flake.nixConfig and asserts the two lists stay aligned.
  # cache.xinux.uz removed 2026-12-30: the zone (oss.uzinfocom.uz) started
  # intermittently returning no A/AAAA records, and a failed lookup
  # hard-errors narinfo queries for every build. It only mirrored the
  # lantian attic - the primary stays. Re-add when its DNS stabilizes.
  # (Same story as cache.nixos.asia, removed 2026-10-31 for TCP timeouts.)
  nixConfig = {
    # slash-free urls only: ncro probes <url>/nix-cache-info and a trailing
    # slash doubles it into a 404 that marks the cache DOWN
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://cache.nixos.org"
      "https://nvix.cachix.org"
      "https://nija.cachix.org"
      "https://hyprland.cachix.org"
      "https://cache.lantian.pub/lantian"
      "https://cache.manic.systems"
      "https://cache.numtide.com"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "hydra.nixos.org-1:CNHJZBh9K4tP3EKF6FkkgeVYsS3ohTl+oS0Qa8bezVs="
      "nvix.cachix.org-1:qVYAfj2oiH0DF3pSs8OfPYI6B0mAZ+h5mMajN+EOL2E="
      "nija.cachix.org-1:wJRNRxBn1M1SAgzVv5ZAMe07ky6bkSSznMH0tEOFdcA="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
      "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    nixpkgs-stable.url = "github:nixos/nixpkgs/nixos-25.05";
    nix-wire.url = "github:semi710/nix-wire";
    docs-theme.url = "github:semi710/docs-theme/v1";
    flake-parts.url = "github:hercules-ci/flake-parts";
    treefmt-nix.url = "github:numtide/treefmt-nix";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-darwin.url = "github:LnL7/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    # hooks for git
    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks.flake = false;

    # sops-nix for managing secrets
    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    # stylix for theming
    stylix.url = "github:danth/stylix";
    stylix.inputs.nixpkgs.follows = "nixpkgs";

    # disk management for nixos installations/configurations
    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";

    # Discord flake
    nixcord.url = "github:kaylorben/nixcord";

    # AI agents (opencode, omp, pi) with shared skills/prompts/mcp/providers.
    # Bump with: `nix flake update s-ai`.
    s-ai.url = "github:semi710/s-ai";
    # one workmux rev everywhere: the release binary embeds skills at its
    # rev, s-ai symlinks the skills from the same input - skew makes
    # `workmux setup` try to overwrite the read-only store symlinks and fail
    s-ai.inputs.workmux.follows = "workmux";

    # freeai.com delegate skill - drafts tests/reviews on the free api while
    # the primary model checks the result; source-only (no flake)
    freeai-skill.url = "github:cheaper-inference/freeai-skill";
    freeai-skill.flake = false;

    # Hermes Agent (Nous Research) - terminal AI agent + gateway.
    # Pinned to PR head via the upstream PR ref: pnpm's macOS directory-clone
    # probe leaves an empty v11/links dir in the pnpm store, so aarch64-darwin
    # diverges from the Linux hash CI pins (NousResearch/hermes-agent#150713).
    # The PR carries #150967's one-line preFixup rmdir + a darwin CI lane.
    # Swap to github:NousResearch/hermes-agent (plain main) once #174628 or
    # #150967 merges.
    hermes-agent.url = "github:NousResearch/hermes-agent/refs/pull/174628/head";

    # pryto - paper-only Hyperliquid research platform (PRIVATE repo;
    # fetched over SSH - nikhil's key authenticates as semi710 on the
    # machines that build). Bump with: `nix flake update pryto`.
    pryto.url = "git+ssh://git@github.com/semi710/pryto";
    pryto.inputs.nixpkgs.follows = "nixpkgs";
    drivehost.url = "git+ssh://git@github.com/semi710/drivehost";
    drivehost.inputs.nixpkgs.follows = "nixpkgs";

    # Understand Anything - codebase-to-knowledge-graph skills (/understand*).
    # Skills are markdown + scripts; the dashboard ships as a prebuilt npx
    # tarball, so the read-only store checkout works as plugin root.
    # Bump with: `nix flake update understand-anything`.
    understand-anything.url = "github:Egonex-AI/Understand-Anything";
    understand-anything.flake = false;

    # yabai with macOS 27 (Golden Gate) scripting-addition support:
    # AhsanFazal/yabai resolves SA offsets for every 27.x build so far
    # (27.0-27.2, both arm64e slices); space focus is SA-based and instant
    # (agg23's synthetic dock-swipes animate). 27.2 loses space --move
    # (Dock rewrite) - stay on 27.0.1 until that's needed.
    # Bump with: `nix flake update yabai`.
    yabai.url = "github:AhsanFazal/yabai";
    yabai.flake = false;

    # KiwiDesk tiling WM: official packages + Home Manager module
    # (github.com/KiwiCanopy/nix). Bump with: `nix flake update kiwicanopy`.
    # FIXME: PR 4 pin (structured settings, layers, lua bindings);
    # revert to github:KiwiCanopy/nix when it merges
    kiwicanopy.url = "github:KiwiCanopy/nix/pull/4/head";

    # nix-index; `,` command available
    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    # ncro - local nix cache route optimizer: races every binary cache
    # behind one localhost substituter. Enabled per host via
    # ndots.cache.ncro.enable (modules/flake/nix/caches.nix). No binary
    # cache upstream - each host compiles the (small) Rust proxy once per
    # version bump.
    ncro.url = "github:manic-systems/ncro";

    # zen till (https://github.com/NixOS/nixpkgs/issues/327982) is resolved.
    # will be resolved once zen comes out of beta.
    zen-browser.url = "github:0xc000022070/zen-browser-flake";

    # Firefox addons/extensions
    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hyprland.url = "github:hyprwm/Hyprland";
    hyprland-contrib = {
      url = "github:hyprwm/contrib";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop stack for linux hosts: Umbriel compositor +
    # Noctalia shell (github.com/noctalia-dev). Inputs supply the nixos
    # and home-manager option modules with flake-built binaries; umbriel,
    # its portal, and the shell are prebuilt on noctalia.cachix.org.
    # Substituters only activate with the generation that adds them, so
    # seed that cache into the running daemon before the first switch
    # (see caches.nix). Bump with `nix flake update umbriel` /
    # `nix flake update noctalia`.
    umbriel.url = "github:noctalia-dev/umbriel/cachix";
    # cachix branch = latest commit CI has cached (docs' recommended pin)
    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    # Noctalia family extras: the native file manager (also the
    # FileChooser portal) and the greetd login screen that mirrors the
    # shell's palette/wallpaper/font
    luciole.url = "github:noctalia-dev/luciole";
    noctalia-greeter.url = "github:noctalia-dev/noctalia-greeter";

    minecraft.url = "github:Infinidoge/nix-minecraft";

    # personal flakes
    nvix.url = "github:semi710/nvix";
    utils.url = "github:semi710/utils";
    naste.url = "github:semi710/naste";
    dragterm.url = "github:semi710/dragterm";
    mltb.url = "github:semi710/mirror-leech-telegram-bot";
    mltb.inputs.nixpkgs.follows = "nixpkgs";

    # workmux: tag-pinned - packages/workmux.nix ships the prebuilt release
    # binary for the same tag; bump tag + package version + hashes together
    # (see `nix flake update workmux` notes in packages/workmux.nix).
    workmux.url = "github:raine/workmux/v0.1.284";

    # zmk keyboard firmware - configs live in semi710/zmk-config
    zmk-config.url = "github:semi710/zmk-config";
  };

  outputs =
    inputs:
    inputs.nix-wire.mkFlake {
      inherit inputs;
      imports = [
        inputs.zmk-config.flakeModules.default
        ./parts
        ./repl.nix
      ];
    };
}
