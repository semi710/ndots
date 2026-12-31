# app-sync registry entry: keycastr (brew cask; homebrew zap deletes the
# io.github.keycastr domain with the cask - see the 2026-12-31 incident).
# misc/keycastr/io.github.keycastr.plist is the canonicalized live prefs
# capture; this module seeds it into the domain when missing. GUI tweaks
# land in misc/ via `just app-sync-stage` (pre-commit drift hook).
{ lib, ... }:
{
  home.activation.keycastrPrefs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # /usr/bin prefix: HM activation PATH carries only nix binaries and
    # defaults exists nowhere else
    if ! /usr/bin/defaults read io.github.keycastr >/dev/null 2>&1; then
      run /usr/bin/defaults import io.github.keycastr ${../../../misc/keycastr/io.github.keycastr.plist}
    fi
  '';
}
