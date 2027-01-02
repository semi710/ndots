# Admin credentials and the library are declarative (modules/nixos/jellyfin.nix):
# sops is the source of truth for the admin password.
# Tailscale-only: port 8096, firewall stays closed.
{
  config,
  flake,
  pkgs,
  ...
}:
let
  flattenScript = pkgs.writeShellScript "jellyfin-flatten" ''
    set -euo pipefail
    FLAT="$STATE_DIRECTORY"
    SRC=${config.services.rclone-mount.mountpoint}/Bot
    test -d "$SRC"

    # rebuild the flat view: clear, rescan, symlink every video into it,
    # name collisions resolve by keeping the first (task dirs contain copies)
    rm -rf "$FLAT";
    mkdir -p "$FLAT"
    find "$SRC" -type f \( -iname '*.mkv' -o -iname '*.mp4' \) -print0 |
      while IFS= read -r -d ''' f; do
        target="$FLAT/$(basename "$f")"
        [ -e "$target" ] || ln -s "$f" "$target"
      done
  '';
in
{
  imports = [
    flake.nixosModules.jellyfin
  ];

  sops.secrets."jellyfin/obox/username" = { };
  sops.secrets."jellyfin/obox/password" = { };

  services.jellyfin = {
    enable = true;
    adminUserFile = config.sops.secrets."jellyfin/obox/username".path;
    adminPasswordFile = config.sops.secrets."jellyfin/obox/password".path;
    plugins = [
      {
        id = "4b9ed42f-5185-48b5-9803-6ff2989014c4"; # Open Subtitles
        src = pkgs.fetchurl {
          url = "https://repo.jellyfin.org/files/plugin/open-subtitles/open-subtitles_25.0.0.0.zip";
          sha256 = "1c0q3fjj7vkcfnscqwmzbszh6dlzhxrx6fsb5brqyyq68bp528lg";
        };
      }
      {
        id = "5c534381-91a3-43cb-907a-35aa02eb9d2c"; # Playback Reporting
        src = pkgs.fetchurl {
          url = "https://repo.jellyfin.org/files/plugin/playback-reporting/playback-reporting_19.0.0.0.zip";
          sha256 = "100ia4daiwlj8d1fjkzknbfq5xjal3g7s5ymfshp1q868kcgd6b5";
        };
      }
    ];
  };

  # gdrive keeps its task-folder structure; Jellyfin gets a flat symlink
  # view of every video file under Bot/ - point the library at /var/lib/jellyfin-flat
  systemd.services.jellyfin-flatten = {
    enable = config.services.rclone-mount.enable;
    description = "Flatten gdrive media into a symlink dir for Jellyfin";
    after = [ "rclone-mount.service" ];
    requires = [ "rclone-mount.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${flattenScript}";
      StateDirectory = "jellyfin-flat";
    };
    path = [ pkgs.findutils ];
  };

  systemd.timers.jellyfin-flatten = {
    enable = config.services.rclone-mount.enable;
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*:0/10";
      Persistent = true;
    };
  };
}
