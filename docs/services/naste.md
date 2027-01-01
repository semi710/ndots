# naste

[naste](https://github.com/semi710/naste) is a minimal, self-hosted paste service. No database, no frameworks, just files. The server runs on obox, the CLI client is available on all hosts via home-manager.

## Architecture

```
naste (CLI) → POST /api/paste → naste-server (obox:8080) → filesystem
                                    ↓
                            public/ private/ metadata/
```

Caddy proxies `paste.semi.sh` to `localhost:8080` on obox. Private pastes require HTTP Basic Auth.

## Server (obox)

Runs as a NixOS system service via `hosts/nixos/obox/services/naste.nix`:

```nix
services.naste-server = {
  enable = true;
  port = 8080;
  openFirewall = false;  # Caddy proxies
  storageLimit = 50 * 1024 * 1024 * 1024;  # 50 GB, oldest pastes evicted when exceeded
  private.userFile = config.sops.secrets."naste/user".path;
  private.passFile = config.sops.secrets."naste/pass".path;
};
```

Use SOPS to create the `naste/user` and `naste/pass` entries in
`secrets/server.yaml`. Never commit plaintext credentials.

The naste module includes its own package via `withPackages` wrapper, so no overlay is needed.

## Client (all hosts)

The CLI client is enabled in `modules/home/naste.nix` (imported by the shared home module):

```nix
programs.naste-client = {
  enable = true;
  endpoint = "https://paste.example.org";
};
```

Replace the example URL with your own server before uploading files.
The shared module sets the endpoint without distributing private credentials.

## Private Credentials

Hosts with sops add private credentials in their user config:

### Home Manager with sops-nix

```nix
sops.secrets."naste/user" = { sopsFile = "${flake}/secrets/server.yaml"; };
sops.secrets."naste/pass" = { sopsFile = "${flake}/secrets/server.yaml"; };
programs.naste-client.private = {
  userFile = config.sops.secrets."naste/user".path;
  passFile = config.sops.secrets."naste/pass".path;
};
```

### Shared workstation module in ndots

```nix
hm.sops.secrets."naste/user".sopsFile = "${flake}/secrets/server.yaml";
hm.sops.secrets."naste/pass".sopsFile = "${flake}/secrets/server.yaml";
hm.programs.naste-client.private = {
  userFile = config.hm.sops.secrets."naste/user".path;
  passFile = config.hm.sops.secrets."naste/pass".path;
};
```

### Standalone home (hosts/home/)

No private credentials. Public paste access only (endpoint from shared module).

!!! note "First deploy after adding secrets"
    Start a new SSH session after deploying. The `PASTE_USER_FILE` and `PASTE_PASS_FILE` session variables are set by home-manager at login.

## Usage

```bash
# Create a paste
echo "hello" | naste
naste file.go
naste -s mycode < script.sh

# Private paste (requires creds)
echo "secret" | naste -p -s secrets

# Fetch a paste
naste get hello
naste get -p hello      # private (uses creds or prompts)
```

## Files

- `hosts/nixos/obox/services/naste.nix` - server config + sops secrets
- `modules/home/naste.nix` - CLI client (endpoint only, shared by all hosts)
- `hosts/nixos/common/workstation.nix` - shared client configuration for workstations
