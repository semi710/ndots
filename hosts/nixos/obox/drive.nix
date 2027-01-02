{
  config,
  flake,
  lib,
  ...
}:
let
  mount = config.services.rclone-mount;
  driveFolder = "Bot";
in
{
  imports = [
    flake.nixosModules.rclone-mount
    flake.inputs.drivehost.nixosModules.default
  ];

  services.rclone-mount = {
    enable = true;
    remote = "gdrive:";
    mountpoint = "/mnt/gdrive";
    configFilePath = config.sops.secrets."rclone/obox".path;
    cacheMaxSize = "20G";
    extraArgs = [
      "--vfs-read-chunk-size=32M"
      "--vfs-read-chunk-size-limit=2G"
      "--vfs-read-ahead=512M"
      "--buffer-size=64M"
    ];
  };

  sops.secrets = lib.mkIf mount.enable {
    "rclone/obox".restartUnits = [ "rclone-mount.service" ];
    "drivehost/password".restartUnits = [ "drivehost.service" ];
  };

  services.drivehost = lib.mkIf mount.enable {
    enable = true;
    directory = "${mount.mountpoint}/${driveFolder}";
    passwordFile = config.sops.secrets."drivehost/password".path;
  };

  systemd.services = lib.mkIf mount.enable {
    jellyfin = {
      wants = [ "rclone-mount.service" ];
      after = [ "rclone-mount.service" ];
      serviceConfig.SupplementaryGroups = [ mount.accessGroup ];
    };
    drivehost = {
      requires = [ "rclone-mount.service" ];
      after = [ "rclone-mount.service" ];
      partOf = [ "rclone-mount.service" ];
      serviceConfig = {
        SupplementaryGroups = [ mount.accessGroup ];
        # Hide sibling folders even if the web process is compromised.
        TemporaryFileSystem = [ "/mnt:ro" ];
        BindReadOnlyPaths = [ config.services.drivehost.directory ];
      };
    };
  };
}
