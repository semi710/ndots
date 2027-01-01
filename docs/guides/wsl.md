# WSL Hosts

Standalone home-manager inside WSL on Windows machines ([zen](../hosts/index.md#standalone-home-configs), dell). The nix side is one line - `imports = [ flake.homeModules.wsl ]` (see [wsl.nix](../modules/home.md#wslnix)) - this guide covers everything around it: Windows setup, SSH reachability over Tailscale, and the Ubuntu bootstrap.

## Windows: install the distro

```powershell
wsl --install -d Ubuntu
```

Reboot when asked. The distro registers as `Ubuntu` (not `Ubuntu-24.04` - check with `wsl -l -v`). First interactive launch asks for a UNIX username: use the one the host file sets (`zen` for `hosts/home/zen.nix`) so home-manager manages the right `$HOME`.

## Windows: autostart at logon

WSL stops an idle distro after ~60s; a logon task boots it, and the always-on services inside (sshd) keep it alive.

```powershell
Register-ScheduledTask -TaskName "WSL Ubuntu autostart" -Action (New-ScheduledTaskAction -Execute "wsl.exe" -Argument "-d Ubuntu --exec /bin/true") -Trigger (New-ScheduledTaskTrigger -AtLogOn) -Settings (New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero))
```

`--exec /bin/true` boots the distro without leaving a console window open. `-AllowStartIfOnBatteries` matters on laptops - tasks skip battery by default.

## Windows: Tailscale + SSH port forward

This example keeps Windows SSH on port 22 and forwards port 2222 to SSH inside WSL. In NAT mode, the WSL address can change after a restart. A scheduled task refreshes the forwarding rule at logon.

!!! warning "Network access"
    The example listens on all Windows interfaces. Restrict the inbound firewall rule to the Tailscale adapter if only tailnet devices should connect.

Install Tailscale on Windows ([download](https://tailscale.com/download) or `winget install Tailscale.Tailscale`) and sign in to the tailnet. Then, once, from an **admin** PowerShell:

```powershell
# 1. The forwarder script: waits for WSL to come up (booting it if
#    needed), then points :2222 at the distro's current IP
@'
$wslIp = ""
for ($i = 0; $i -lt 30 -and -not $wslIp; $i++) {
    $wslIp = ((wsl -d Ubuntu hostname -I 2>$null) | Out-String).Trim().Split(" ")[0]
    if (-not $wslIp) { Start-Sleep -Seconds 2 }
}
if ($wslIp) {
    netsh interface portproxy delete v4tov4 listenport=2222 listenaddress=0.0.0.0 2>$null
    netsh interface portproxy add v4tov4 listenport=2222 listenaddress=0.0.0.0 connectport=22 connectaddress=$wslIp
    Write-Host "forwarding :2222 -> ${wslIp}:22"
}
'@ | Set-Content "$env:USERPROFILE\wsl-ssh-forward.ps1"

# 2. Let 2222 in (Windows' own sshd-in rule covers 22; scope to the
#    Tailscale adapter in the firewall UI if the home LAN shouldn't see it)
New-NetFirewallRule -DisplayName "WSL SSH in 2222" -Direction Inbound -Action Allow -Protocol TCP -LocalPort 2222

# 3. Refresh the forward at every logon, elevated (distro must be up
#    first - hence the retry loop in the script)
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File `"$env:USERPROFILE\wsl-ssh-forward.ps1`""
Register-ScheduledTask -TaskName "WSL SSH forward" -Action $action -Trigger (New-ScheduledTaskTrigger -AtLogOn) -RunLevel Highest

# 4. Establish the forward now and verify
& "$env:USERPROFILE\wsl-ssh-forward.ps1"
netsh interface portproxy show all
```

Re-running step 3 fails with "file already exists" - `Unregister-ScheduledTask -TaskName "WSL SSH forward" -Confirm:$false` first. After this, from any tailnet machine:

```bash
ssh -p 2222 linux-user@windows-host   # WSL
ssh windows-user@windows-host         # Windows
```

Replace the usernames with the respective local accounts and `windows-host` with the Windows device's [MagicDNS name](../services/tailscale.md#tailnet).

!!! note "Alternative: Tailscale inside WSL"
    Running tailscaled inside the distro instead (`curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up --hostname=zen`) makes it its own tailnet node - no portproxy, no refresh task, no firewall rule, and it works regardless of WSL IP changes. The Windows-side forward above was chosen to keep one node per physical machine; flip to this if the portproxy ever becomes annoying.

## Ubuntu: one-time bootstrap

Inside the distro (`wsl -d Ubuntu`):

```bash
# fresh WSL images ship a stale package index - installs 404 without this
sudo apt update
sudo apt install openssh-server
sudo systemctl enable --now ssh

# nix (Determinate installer), then open a fresh shell
curl -L https://install.determinate.systems/nix | sh -s -- install
```

Deploys rsync the tree from a dev machine (`just deploy zen@zen`), so the box itself needs no GitHub access. Only if you want the repo on the box (iterating there, pulling updates yourself) - provision a read-only deploy key:

```bash
ssh-keygen -t ed25519 -C "zen-wsl" -N "" -f ~/.ssh/id_ed25519
cat ~/.ssh/id_ed25519.pub
```

Add it under the ndots repo's Settings → Deploy keys (leave write access off). Then clone and switch:

```bash
git clone git@github.com:semi710/ndots.git
cd ndots
nix run github:nix-community/home-manager -- switch --flake .#zen
```

Standalone home-manager can't change the login shell; do it once after the first switch:

```bash
sudo chsh -s $(command -v zsh) $USER
```

No secrets land on WSL hosts by design (the Windows side can read the distro filesystem) - see the [wsl module](../modules/home.md#wslnix) for what that means for the AI agents.

## Deploying remotely

The ssh module ships `zen` (and `ballu`) as matchBlocks - port, user and jump host baked in - and `just deploy` rsyncs the current working tree to the host and activates it there. No git, no deploy key, no push needed - uncommitted changes deploy too:

```bash
just deploy zen@zen             # WSL on zen - current working tree
just deploy zen@zen master      # a specific commit/branch/tag instead
just deploy dell@ballu          # WSL on dell (jumps via obox per the matchBlock)
```

Before deploying, check `users.me.sshPublicKeys` in `config.nix`. Activation writes those keys to `~/.ssh/authorized_keys`. The first connection may require the Linux account password. Later connections can use the matching private key.

## Why the distro stays up

Modern WSL (2.6+, incl. 3.x) power-offs a distro ~15 seconds after the last Windows-side session exits - **even with systemd services running** (microsoft/WSL#13416; from the guest it looks like a clean poweroff). `vmIdleTimeout` does not help - that governs the VM layer. The `[general] instanceIdleTimeout=-1` setting in `.wslconfig` is what disables it:

```powershell
Set-Content "$env:USERPROFILE\.wslconfig" "[general]`ninstanceIdleTimeout=-1"
wsl --shutdown
```

Three pieces then cooperate: that setting removes the reaper, the autostart task boots the distro at logon, and sshd (systemd) runs from that point on. Kill any one of the three and SSH becomes unreachable until the next logon.
