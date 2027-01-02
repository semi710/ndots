{ pkgs, ... }:
let
  unit = "filebrowser-quantum.service";
  state = "/var/lib/filebrowser-quantum";
  done = "/var/lib/.ndots-retired-filebrowser-quantum";
in
{
  # FIXME: Remove this migration once mach, obox, dsd and semi have switched successfully.
  systemd.services.retire-legacy-state = {
    wantedBy = [ "multi-user.target" ];
    conflicts = [ unit ];
    after = [ unit ];
    unitConfig.ConditionPathExists = "!${done}";
    serviceConfig.Type = "oneshot";
    path = [ pkgs.gawk ];
    script = ''
      set -eu
      test "$(realpath -e /var/lib)" = /var/lib
      test ! -L ${state}
      if test -e ${state}; then
        test -d ${state}
        test "$(${pkgs.systemd}/bin/systemctl show -p ActiveState --value ${unit})" = inactive
        # Bind mounts can share the same device as the state directory.
        awk -v dir=${state} '$5 == dir || index($5, dir "/") == 1 { exit 1 }' /proc/self/mountinfo
        rm -r --one-file-system -- ${state}
      fi
      mkdir -m 0700 ${done}
    '';
  };
}
