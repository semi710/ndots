{
  flake,
  lib,
  config,
  ...
}:
{
  imports = [
    flake.flakeModules.nix

    flake.darwinModules.settings
    flake.darwinModules.brew
    flake.darwinModules.stylix
    flake.darwinModules.sharedModules
    # local cache-route proxy behind localhost:8080 (enabled per host in
    # modules/flake/nix/caches.nix); darwin runs it as a launchd daemon
    # under _ncro - no socket activation on this platform
    flake.inputs.ncro.darwinModules.ncro
  ];

  services.ncro = lib.mkIf config.ndots.cache.ncro.enable {
    enable = true;
    # launchd logs to an unrotated /var/lib/ncro/ncro.log - ncro logs every
    # narinfo lookup at info, so warn keeps the file small (the proxy's
    # routing stays observable via /status and /metrics)
    settings = config.ndots.cache.ncro.settings // {
      logging.level = "warn";
    };
  };

  # Backup conflicting home files instead of failing activation
  home-manager.backupFileExtension = "backup";
}
