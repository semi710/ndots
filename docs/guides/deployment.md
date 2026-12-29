# Deployment

All deployment is handled via `just` recipes using [nh](https://github.com/nix-community/nh).

## Commands

```bash
just deploy              # Current host (auto-detects NixOS vs Darwin)
just deploy obox         # Remote deploy to obox (builds on obox)
just deploy mach         # Remote deploy to mach
just deploy dsd          # Remote deploy to dsd
just deploy semi         # Remote deploy to semi
just deploy zen@zen      # WSL home-manager host (rsyncs the tree, builds on host)
just deploy dell@ballu   # WSL via the obox jump (alias from the ssh module)
just deploy zen@zen master   # Pinned deploy: that commit/branch/tag instead of the working tree
just home nikhil         # Home-manager only (run on target machine)
```

## How It Works

`just deploy` auto-detects the platform:

- **Darwin** → `nh darwin switch . -H jp-mbp`
- **NixOS (local)** → `nh os switch .`
- **NixOS (remote)** → `nh os switch .#<host> --target-host <user>@<host>`
- **Standalone home-manager (remote Linux)** → rsyncs the working tree to `/tmp/ndots` on the host, builds `legacyPackages.x86_64-linux.homeConfigurations.<user>.activationPackage` there and activates it - no git or deploy key needed on the host, uncommitted changes deploy

Remote hosts use passwordless sudo (`--elevation-strategy passwordless`).

Extra args classify themselves - a port (`-p 2222`, `2222`, `port=2222`) or a ref (`master`, a sha) in any position. When no port is passed, `-p` is omitted so a `Host` alias from the ssh module supplies it. Commit-pinned deploys are HM-only (`nh os switch` always builds the local checkout).

## Other Commands

```bash
just build <host>   # Dry build (eval only, no compilation)
just iso            # Build installer ISO
just fmt            # Format nix files (treefmt)
just update         # Update flake lock
just check          # Check flake (eval all configs)
just gc             # Garbage collect all profiles
```

## SSH Host Aliases

`modules/home/ssh.nix` renders `~/.ssh/config` on every flake-managed machine - including the WSL aliases `zen` and `ballu` (port 2222, ballu jumps via obox). NixOS fleet hosts rely on Tailscale MagicDNS and name the user in the deploy target.

Non-flake clients need their own `~/.ssh/config` entries:

```
Host obox
    HostName obox
    User nikhil

Host mach
    HostName mach
    User niksingh710

Host semi
    HostName semi
    User nikhil.singh

Host dsd
    HostName dsd
    User nikhil.singh
```

Tailscale MagicDNS resolves hostnames automatically - no `/etc/hosts` entries needed.
