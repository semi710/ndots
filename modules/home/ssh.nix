{ lib, pkgs, ... }:
{
  # Home-manager ssh config
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      # fleet ssh aliases for the WSL hosts: they ride :2222 through their
      # Windows tailscale nodes (see docs/guides/wsl.md); ballu sits on the
      # coydog-fish tailnet, reached by jumping via obox's public IP
      zen = {
        hostname = "zen.persian-vega.ts.net";
        port = 2222;
        user = "zen";
      };
      ballu = {
        hostname = "ballu.coydog-fish.ts.net";
        port = 2222;
        user = "dell";
        proxyJump = "nikhil@140.245.237.190";
      };

      "*" = lib.mkMerge [
        {
          forwardAgent = true;
          addKeysToAgent = "yes";
          # etm first for modern sshd (OpenSSH 10 defaults dropped non-etm MACs),
          # plain hmac-sha2 kept for legacy servers
          macs = "hmac-sha2-512-etm@openssh.com,hmac-sha2-256-etm@openssh.com,umac-128-etm@openssh.com,hmac-sha2-512,hmac-sha2-256";
          # prepend the hybrid PQ KEXs: macOS ships /etc/ssh/crypto.conf with
          # "KexAlgorithms ^ecdh-sha2-nistp256", which puts classical ECDH first
          # and wins the negotiated algorithm; user config is read last so this
          # restores mlkem/sntrup to the head of the list
          kexAlgorithms = "^mlkem768x25519-sha256,sntrup761x25519-sha512";
          # For home-manager setups we need to modify /etc/ssh/ssh_config
          # AcceptEnv LANG LC_* JUSPAY_API_KEY ANTHROPIC_* GITHUB_* OPENROUTER_* OPENCODE_*
          sendEnv = [
            "JUSPAY_*"
            "GITHUB_*"
            "ANTHROPIC_*"
            "OPENROUTER_*"
            "OPENCODE_*"
            "FZF_PREVIEW_*"
          ];
        }
        (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
          # UseKeychain is Apple-only; IgnoreUnknown lets vanilla openssh (nix, devshells) skip it
          IgnoreUnknown = "UseKeychain";
          useKeychain = true;
        })
      ];
    };
  };
  # To avoid collision in home-manager
  # see: https://github.com/nix-community/home-manager/issues/4199
  home.file.".ssh/config".force = true;
  services.ssh-agent = lib.mkIf pkgs.stdenv.hostPlatform.isLinux { enable = true; };
}
