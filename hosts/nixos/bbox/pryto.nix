# pryto - supervised paper trading (PAPER ONLY - no real orders).
# Runs from the pinned flake input package; state (SQLite db, configs,
# strategies, backups) lives in /var/lib/pryto and survives upgrades.
# Example configs are seeded on first run (pryto-seed.service) - review
# and tune them, especially config.risk.toml thresholds.
#
# Operations: journalctl -u pryto-supervisor -f, `pryto-paper status`
# (via nix shell nixpkgs# - or ssh and run the packaged binary).
# Runbook: the pryto repo's context/operations/paper-trading-runbook.md
# (also installed in the package under share/doc/pryto/runbook.md).
{
  config,
  flake,
  ...
}:
{
  imports = [ flake.inputs.pryto.nixosModules.pryto ];

  # dashboard password: add to secrets/server.yaml with
  #   sops --set '["pryto/dashboard-password"] "your-password"' secrets/server.yaml
  sops.secrets."pryto/dashboard-password" = {
    owner = "pryto";
    sopsFile = "${flake}/secrets/server.yaml";
  };

  services.pryto = {
    enable = true;
    # package defaults to the pinned flake revision - override here to
    # test a specific branch/commit before bumping the lock
    # package = flake.inputs.pryto.packages.aarch64-linux.pryto;

    dashboard = {
      enable = true;
      # port 8420, bound everywhere but firewalled to tailscale0 only;
      # visit http://bbox:8420 (or the tailscale IP) from the tailnet,
      # user "pryto" + the sops password
      basicAuthPasswordFile = config.sops.secrets."pryto/dashboard-password".path;
    };

    settings = {
      # optional external alerting: set webhookUrlEnv + environmentFile
      # (sops) once a receiver exists; until then alerts go to the log
      # and incidents are persisted in the database
      # webhookUrlEnv = "PRYTO_WEBHOOK_URL";
      # environmentFile = "/run/secrets/pryto";
    };
  };
}
