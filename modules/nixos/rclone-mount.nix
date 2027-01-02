{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.rclone-mount;
in
{
  options.services.rclone-mount = {
    enable = lib.mkEnableOption "rclone mount";

    remote = lib.mkOption {
      type = lib.types.str;
      example = "gdrive:";
      description = "Remote:path to mount.";
    };

    mountpoint = lib.mkOption {
      type = lib.types.str;
      default = "/mnt/rclone";
      description = "Where to mount the remote.";
    };

    configFilePath = lib.mkOption {
      type = lib.types.str;
      description = "Absolute runtime path to an rclone.conf, typically a sops-nix secret.";
    };

    accessGroup = lib.mkOption {
      type = lib.types.str;
      default = "rclone-readers";
      description = "Local group allowed to read the mount.";
    };

    cacheMaxSize = lib.mkOption {
      type = lib.types.str;
      default = "10G";
      description = "VFS cache size cap (--vfs-cache-max-size).";
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Extra rclone mount flags, e.g. [ \"--dir-cache-time\" \"1h\" ].";
    };
  };

  config = lib.mkIf cfg.enable {
    users.groups.${cfg.accessGroup} = { };
    programs.fuse.userAllowOther = lib.mkDefault true;

    systemd.services.rclone-mount = {
      description = "rclone mount (${cfg.remote} at ${cfg.mountpoint})";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      path = [ pkgs.fuse3 ];
      preStart = ''
        mkdir -p ${lib.escapeShellArg cfg.mountpoint}
        # OAuth refreshes need a writable copy, never the SOPS-managed source.
        install -m600 ${lib.escapeShellArg cfg.configFilePath} "$RUNTIME_DIRECTORY/rclone.conf"
      '';

      serviceConfig = {
        Type = "notify";
        Group = cfg.accessGroup;
        RuntimeDirectory = "rclone-mount";
        RuntimeDirectoryMode = "0700";
        CacheDirectoryMode = "0700";
        ExecStart = lib.escapeShellArgs (
          [
            (lib.getExe pkgs.rclone)
            "mount"
            cfg.remote
            cfg.mountpoint
            "--config"
            "%t/rclone-mount/rclone.conf"
            "--read-only"
            "--allow-other"
            "--default-permissions"
            "--umask"
            "027"
            "--option"
            "auto_unmount"
            "--vfs-cache-mode"
            "full"
            "--vfs-cache-max-size"
            cfg.cacheMaxSize
            "--cache-dir"
            "%C/rclone-mount"
          ]
          ++ cfg.extraArgs
        );
        CacheDirectory = "rclone-mount";
        Restart = "on-failure";
        RestartSec = 10;
      };
    };
  };
}
