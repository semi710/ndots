# Tailscale

[Tailscale](https://tailscale.com/) mesh VPN connects all hosts. Each host authenticates with an auth key from sops.

## Module

`modules/nixos/tailscale.nix` - just enables the service:

```nix
{ ... }: {
  services.tailscale.enable = true;
}
```

Hosts wire the auth key from sops:

```nix
sops.secrets."tailscale_auth_key" = { };
services.tailscale.authKeyFile = config.sops.secrets."tailscale_auth_key".path;
```

## Tailnet

With MagicDNS enabled, use either name from another device on your tailnet:

- `<hostname>` (MagicDNS)
- `<hostname>.<tailnet>.ts.net` (fully qualified name using your tailnet's DNS suffix)

## Firewall

The following NixOS setting trusts all traffic arriving on `tailscale0`:

```nix
networking.firewall.trustedInterfaces = [ "tailscale0" ];
```

This applies to every port. To expose only specific TCP ports, use
`networking.firewall.interfaces.tailscale0.allowedTCPPorts` instead. Check
public firewall rules separately.

## Auth Keys

Stored in sops:

- `secrets/office.yaml` → `tailscale_auth_key` (for semi, dsd)
- `secrets/server.yaml` → `tailscale_auth_key` (for obox, mach)
