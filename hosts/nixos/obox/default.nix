# Beszel hub on Oracle Cloud (obox).
{ flake, ... }:
{
  imports = [
    ../common/retire-state.nix
    (import ../common/cloud.nix { hostName = "obox"; })
  ]
  ++ flake.inputs.nix-wire.lib.autoImport ./.;

  networking.firewall.trustedInterfaces = [ "tailscale0" ];
}
