# Minecraft

Paper server on **obox**, via the `nix-minecraft` flake input. Declared in `modules/nixos/minecraft/` and imported by `hosts/nixos/obox/minecraft.nix`.

## Configuration

- Paper 26.2 (`pkgs.paperServers.paper-26_2`), port `25565` TCP, `openFirewall = true`
- Simple Voice Chat on UDP `24454` (`networking.firewall.allowedUDPPorts`)
- `online-mode = false` (offline mode, matches by name), `white-list = true`
- Whitelist lives in `modules/nixos/minecraft/users.nix`
- State (world, logs, rendered `server.properties`) under `/srv/minecraft/obox`

!!! warning "Restrict network access"
    Offline mode does not verify player identities. A name-based allowlist
    cannot prevent impersonation. Keep the server on a trusted private
    network or require account verification before allowing public access.

## Connect

Multiplayer -> Add Server -> `<obox-ip>:25565`. Port is the default, so the bare IP works. Voice chat additionally needs UDP `24454` reachable.

## Network access on Oracle Cloud

If you use Oracle Cloud, the virtual network and the host firewall must
both permit traffic. Allow only trusted client addresses. Skip the voice
chat rule if you do not use that plugin.

Console: **Networking -> Virtual Cloud Networks -> <VCN> -> Security Lists** (or the instance's NSG) -> **Add Ingress Rules**:

| Source | IP Protocol | Destination Port Range | Description |
|---|---|---|---|
| Trusted client subnet | TCP | `25565` | Minecraft |
| Trusted client subnet | UDP | `24454` | Simple Voice Chat |

## Verify

```bash
# from a client
nc -vz server.example.org 25565

# on obox
systemctl status minecraft-server-obox
sudo ss -lntup | grep -E '25565|24454'
sudo iptables -L nixos-fw -n | grep -E '25565|24454'
sudo tail -40 /srv/minecraft/obox/logs/latest.log
```

| Symptom | What to check |
|---|---|
| `nc` times out | Check the address, route and firewall rules. |
| `nc` succeeds but the client disconnects | Read the server log and check the allowlist. |
| `ss` shows the listener but no join appears in the log | Check network rules between the client and host. |

## Whitelist

Add the player's name and UUID to `modules/nixos/minecraft/users.nix`,
then redeploy your server. Replace the placeholders with your own values.

```nix
services.minecraft-servers.servers.obox.whitelist = {
  examplePlayer = "<player-uuid>";
};
```

Offline-mode UUIDs differ from verified account UUIDs. Review the allowlist
when changing authentication modes.
