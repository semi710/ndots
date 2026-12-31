# uvim has no config file - its settings (and the autolearn beliefs that
# record where text writes fail per app) live in the io.github.celve.uvim
# defaults domain. misc/uvim/ holds the canonicalized capture; this seeds
# the domain when missing (fresh machine, homebrew zap). Drift lands in
# misc/ via `just app-sync-stage` (pre-commit drift hook).
{ lib, ... }:
{
  home.activation.uvimPrefs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # /usr/bin prefix: HM activation PATH carries only nix binaries
    if ! /usr/bin/defaults read io.github.celve.uvim >/dev/null 2>&1; then
      run /usr/bin/defaults import io.github.celve.uvim ${../../../misc/uvim/io.github.celve.uvim.plist}
    fi
  '';
}
