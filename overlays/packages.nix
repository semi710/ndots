{ inputs, ... }:
final: prev:
let
  inherit (inputs) self;

  # selfPkgs = packages defined in ./packages/*.nix (auto-discovered by
  # nix-wire and exposed as self.packages.${system}).
  selfPkgs = self.packages.${final.stdenv.hostPlatform.system};
in
{
  # From other flake inputs
  stable = import inputs.nixpkgs-stable {
    allowUnfree = true;
    inherit (prev.stdenv.hostPlatform) system;
    overlays = prev.lib.attrValues inputs.self.overlays;
  };

  # From ./packages
  stremio-enhanced = selfPkgs.stremio-enhanced;
  airsync = selfPkgs.airsync;
  hammerspoon = selfPkgs.hammerspoon;
  road-rage = selfPkgs.road-rage;
  skhd-zig = selfPkgs.skhd-zig;
  aria2tui = selfPkgs.aria2tui;
  copy = selfPkgs.copy;
  sklauncher = selfPkgs.sklauncher;
  sklauncher-beta = selfPkgs.sklauncher-beta;
  bitbucket-mcp = selfPkgs.bitbucket-mcp;
  agent-natalie = selfPkgs.agent-natalie;
  neru = selfPkgs.neru;
  uvim = selfPkgs.uvim;

  # nixpkgs carries 0.10.5; bump to the current release so keycastr leaves
  # homebrew entirely (cleanup=zap deletes prefs domains with the cask -
  # see the 2026-12-31 incident). Same prebuilt-zip shape upstream.
  # FIXME: drop when nixpkgs keycastr >= 0.11.1
  keycastr = prev.keycastr.overrideAttrs (old: {
    version = "0.11.1";
    src = prev.fetchurl {
      url = "https://github.com/keycastr/keycastr/releases/download/v0.11.1/KeyCastr.app.zip";
      hash = "sha256-cft92QqbuW3imQSZ2igM4D4Ty9VZp3R3UVGRhkl3plw=";
    };
  });
  kblight = selfPkgs.kblight;
  modern-glass = selfPkgs.modern-glass;
  vpn-split = selfPkgs.vpn-split;
  xyne-cli = selfPkgs.xyne-cli;
  workmux = selfPkgs.workmux;

  # fork carries current macOS 27 SA offsets (see flake.nix note); keep the
  # LC_UUID fix - macOS 27 dyld rejects dlopen of images without LC_UUID and
  # nixpkgs' -no_uuid kills the scripting-addition payload inside Dock
  yabai = prev.yabai.overrideAttrs (old: {
    version = "unstable-${inputs.yabai.shortRev}";
    src = inputs.yabai;
    doInstallCheck = false; # fork still reports the last tagged version
    postPatch = builtins.replaceStrings [ "-Wl,-no_uuid" ] [ "" ] old.postPatch;
  });

  # nixpkgs carries tmux 3.8 now; the override stays only for the
  # XTVERSION fix below - upstream tmux 3.8 still rejects the duplicate
  # reply that allow-passthrough produces
  tmux = prev.tmux.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      # with allow-passthrough, pane XTVERSION queries get answered by the outer
      # terminal; the duplicate reply was rejected here and fell through the key
      # parser, typing "kitty(x.y)" into the active pane (ESC P > | k i run as
      # normal-mode keys, the rest lands in the buffer). consume duplicates.
      # drop this if upstream ever consumes repeated extended-DA replies
      sed -i 's/if (tty->flags \& TTY_HAVEXDA)/if (0)/' tty-keys.c
      grep -q 'if (0)' tty-keys.c
    '';
  });

  # FIXME: drop when nixpkgs ships minimal-tmux-status >= 0-unstable-2026-10-30
  # (NixOS/nixpkgs#609419) - resets window-status-current-style, tmux 3.8
  # defaults it to underscore (underlines the active window pill)
  tmuxPlugins = prev.tmuxPlugins // {
    minimal-tmux-status = prev.tmuxPlugins.minimal-tmux-status.overrideAttrs (_: {
      version = "0-unstable-2026-10-30";
      src = prev.fetchFromGitHub {
        owner = "semi710";
        repo = "minimal-tmux-status";
        rev = "55476bf82e57002d4790754321fe8c87cd6829f0";
        hash = "sha256-M21OnqXAFQ+L6kdnsf8Eu/ELvJk0blXpZfNsJw2P3VE=";
      };
    });
  };

  # From an external pinned flake
  putils = inputs.utils.packages.${prev.stdenv.hostPlatform.system};
  drag = inputs.dragterm.packages.${final.stdenv.hostPlatform.system}.drag;
  # nixpkgs sesh ships no completions; generate them in the package itself
  # like workmux does, so they land in share/zsh/site-functions and any
  # consumer (hm's programs.sesh) gets them
  # FIXME: drop when nixpkgs sesh ships completions
  sesh = prev.sesh.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ prev.installShellFiles ];
    postInstall = (old.postInstall or "") + ''
      installShellCompletion --cmd sesh \
        --zsh <($out/bin/sesh completion zsh)
    '';
  });
  # nixpkgs >= 2.34.0 now covers the worktree-aware session naming
  # (git_namer_use_worktree_root/git_dir_length)
  # workmux skills still ride s-ai's plugin from the flake input (ndots pins
  # one rev via s-ai.inputs.workmux.follows); the binary comes from
  # packages/workmux.nix (upstream's prebuilt release tarball for the same tag)
}
