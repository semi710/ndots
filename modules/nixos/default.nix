{
  flake,
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (flake.inputs) nix-cachyos-kernel;
in
{
  imports = [
    flake.flakeModules.nix
    flake.nixosModules.stylix
    flake.nixosModules.deploy
    # local cache-route proxy behind localhost:8080 (enabled per host in
    # modules/flake/nix/caches.nix)
    flake.inputs.ncro.nixosModules.ncro
  ];

  # socket activation: systemd holds :8080 from boot, so the generation
  # that points nix at ncro can rely on it without an ncro-first ordering
  # hack. journald stamps log lines itself.
  services.ncro = lib.mkIf config.ndots.cache.ncro.enable {
    enable = true;
    socketActivation = true;
    settings = config.ndots.cache.ncro.settings // {
      logging.timestamps = false;
    };
  };

  home-manager.sharedModules = [
    flake.homeModules.default
  ];

  # Backup conflicting home files instead of failing activation
  home-manager.backupFileExtension = "backup";

  programs.nix-ld.enable = true;
  services.envfs.enable = true;
  environment.systemPackages = with pkgs; [
    # ensuring some packages to be available for every user
    bash
    coreutils
    curl
    wget
    git
    gnutar
    gzip
    xz
    xdg-utils
    openssh
    # nh renders generation diffs remotely only when the target has dix
    dix
  ];

  nixpkgs.overlays = [
    nix-cachyos-kernel.overlays.pinned
  ];
}
