# Contains override for packages/moduels
# Most of my modules are meant to be used by multiple users
# and multiple people online.
# here in this config file i override them according to my needs
{
  flake,
  pkgs,
  lib,
  config,
  ...
}:
let
  jp = (import (flake + "/config.nix")).users.jp;
  host = (import (flake + "/config.nix")).users.me;
in
{
  # users specific home modules
  imports = [
    # KiwiDesk test: uncomment with the active_color line below to
    # bring jankyborders back
    # (flake.homeModules.darwin + "/jankyborders.nix")
    (flake.homeModules.darwin + "/hammerspoon.nix")
    (flake.homeModules.darwin + "/keycastr.nix")
    (flake.homeModules.darwin + "/neru.nix")
    (flake.homeModules.darwin + "/uvim.nix")

    flake.homeModules.sops
    flake.homeModules.ai
    flake.homeModules.syncthing
    flake.homeModules.naste
    flake.inputs.hermes-agent.homeManagerModules.default

    # KiwiDesk test: replaces yabai + skhd + jankyborders
    (flake.homeModules.darwin + "/kiwidesk")
  ];

  # extensions need the wrapped bundle, at the cost of the upstream signature
  programs.zen-browser.darwin.packageMode = "wrapped";

  # PAC file: "try mihomo proxy, fall back to DIRECT if it's down."
  # When mihomo runs -> proxy works -> split routing (work via GP, rest bypass).
  # When mihomo is off -> connection refused (instant, localhost) -> DIRECT -> GP-only.
  # No browser restart needed on enable/reset.
  home.file.".config/vpn-split/proxy.pac".text = ''
    function FindProxyForURL(url, host) {
        return "PROXY 127.0.0.1:7890; DIRECT";
    }
  '';

  programs.zen-browser.profiles.default.settings = {
    "network.proxy.type" = 2;
    "network.proxy.autoconfig_url" = "file://${config.home.homeDirectory}/.config/vpn-split/proxy.pac";
  };

  # CLI proxy toggle: curl/git/etc don't understand PAC files, so they need
  # env vars to use mihomo. Lives here (not the shared shell module) because
  # only this host has vpn-split. Fresh processes only - a running opencode
  # daemon keeps its own env. 7890 matches MIXED_PORT in packages/vpn-split.nix
  # psmitm: prompt_security agent-traffic inspection (separate concern from
  # routing); localhost stays direct so agent<->daemon sockets aren't
  # intercepted; NODE_EXTRA_CA_CERTS makes node/bun trust the re-signed TLS.
  programs.zsh.initContent = lib.mkAfter ''
    proxy() {
      case "''${1:-on}" in
        on)
          if ! vpn-split status 2>/dev/null | grep -q "mihomo: running"; then
            echo "proxy: mihomo not running - use: vpn-split enable" >&2
            return 1
          fi
          export http_proxy="http://127.0.0.1:7890"
          export https_proxy="http://127.0.0.1:7890"
          export all_proxy="http://127.0.0.1:7890"
          export HTTP_PROXY="$http_proxy"
          export HTTPS_PROXY="$https_proxy"
          export ALL_PROXY="$all_proxy"
          export no_proxy="$(vpn-split no-proxy)"
          export NO_PROXY="$no_proxy"
          echo "proxy: on (mihomo 127.0.0.1:7890) - bypassing: $no_proxy"
          ;;
        off)
          unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY no_proxy NO_PROXY
          echo "proxy: off"
          ;;
        *)
          echo "usage: proxy [on|off]" >&2
          return 1
          ;;
      esac
    }

    psmitm() {
      case "''${1:-on}" in
        on)
          export HTTP_PROXY="http://127.0.0.1:3636"
          export HTTPS_PROXY="http://127.0.0.1:3636"
          export http_proxy="http://127.0.0.1:3636"
          export https_proxy="http://127.0.0.1:3636"
          export NO_PROXY="127.0.0.1,localhost,::1"
          export no_proxy="127.0.0.1,localhost,::1"
          export NODE_EXTRA_CA_CERTS="/Users/Shared/.prompt_security/.certs/mitmproxy-ca-cert.pem"
          echo "psmitm: prompt_security mitm on (:3636, localhost direct) - psmitm off to reset"
          ;;
        off)
          unset HTTP_PROXY HTTPS_PROXY http_proxy https_proxy NO_PROXY no_proxy NODE_EXTRA_CA_CERTS
          echo "psmitm: off"
          ;;
        *)
          echo "usage: psmitm [on|off]" >&2
          return 1
          ;;
      esac
    }
  '';

  # copyApps restores the store bundle (and its unusable signature) every
  # deploy, so re-sign Zen ad hoc after the copy; launchd refuses to spawn
  # a bundle with an invalid signature on Apple Silicon. scoped to Zen and
  # best-effort: other bundles verify as invalid and are fine in practice
  home.activation.resignApps = lib.hm.dag.entryAfter [ "copyApps" ] ''
    for app in "$HOME/Applications/Home Manager Apps/Zen Browser"*.app; do
      [ -d "$app" ] || continue
      if ! /usr/bin/codesign --verify "$app" >/dev/null 2>&1; then
        /bin/chmod -R u+w "$app"
        /usr/bin/codesign --force --deep --sign - "$app" || true
      fi
    done
  '';

  # KiwiDesk: replaces yabai + skhd + jankyborders
  kiwidesk = {
    enable = true;
    initLua = # lua
      ''
        -- focus border from the stylix palette, like the old
        -- jankyborders active_color
        border.set_focused_color("#${config.lib.stylix.colors.base06}")

        -- bar fill: 25% alpha under the glass, like the KiwiHub panels
        kiwishelf.set_fill_color("#${config.lib.stylix.colors.base00}40")

        -- 5.0 bar handle: thin, matched to the palette
        kiwishelf.set_handle_color("#${config.lib.stylix.colors.base04}")
        kiwishelf.set_handle_thickness(2)

        -- floating windows never carry a window level, so a clicked
        -- tile can cover them - resting the pointer on the float
        -- raises it again (closest to "keep above" until a rule lands)
        mouse.set_hover_focus(true)
      '';
  };

  # window control for AI agents - same API as the CLI (kiwidesk
  # mcp serves the whole command set over stdio)
  s-ai.mcp.servers.kiwidesk = {
    command = "${config.programs.kiwidesk.package}/bin/kiwidesk";
    args = [ "mcp" ];
  };

  home.packages = with pkgs; [
    iina
    sklauncher-beta
    # Homerow replacement: recursive-grid/hints/scroll modes, no per-app setup
    neru
    # system-wide vim mode via Accessibility (replaces VimMode.spoon; jk is
    # gone - uvim enters Normal on Esc or ctrl-[ only)
    uvim
    vpn-split
    # office AI agent TUI (vendored npm tarball, see packages/xyne-cli.nix)
    xyne-cli
    # bb wrapper mirrors hosts/nixos/common/workstation.nix, so bb works the
    # same on both machines
    (writeShellScriptBin "bb" ''
      export BITBUCKET_URL="$(cat ${config.sops.secrets."bitbucket/url".path})/rest"
      export BITBUCKET_ACCESS_TOKEN="$(cat ${config.sops.secrets."bitbucket/token".path})"
      export BITBUCKET_USERNAME="$(cat ${config.sops.secrets."bitbucket/username".path})"
      exec ${lib.getExe bitbucket-cli} "$@"
    '')
    # keystroke visualizer (nix overlay bump 0.11.1 - off homebrew so zap
    # can never delete its prefs domain again)
    keycastr
  ];

  services.syncthing = {
    guiCredentials = {
      username = jp.username;
      passwordFile = config.sops.secrets."syncthing/jp-mbp/password".path;
    };
    cert = config.sops.secrets."syncthing/jp-mbp/cert".path;
    key = config.sops.secrets."syncthing/jp-mbp/key".path;
    # Override notes folder to real iCloud path.
    # ~/.notes is a symlink to Obsidian's iCloud container; FSEvents doesn't fire
    # through symlinks, so Syncthing's fs watcher never sees new files.
    settings.folders."${config.home.homeDirectory}/.notes".path =
      "${config.home.homeDirectory}/Library/Mobile Documents/iCloud~md~obsidian/Documents/notes";
  };

  programs.hermes-agent.enable = true;

  services.hermes-agent = {
    enable = true;
    gateway.enable = true;
    settings = {
      model = {
        # juspay grid is only reachable over the work VPN from this Mac
        base_url = "https://grid.ai.juspay.net/v1";
        default = "glm-latest";
        api_key = "\${JUSPAY_API_KEY}";
      };
      # classic CLI gets modal vi editing; TUI composer waits on
      # NousResearch/hermes-agent#118517
      display.vim_mode = true;
      terminal = {
        backend = "local";
        timeout = 180;
      };
    };
    environmentFiles = [ config.sops.secrets."hermes/env".path ];
  };

  # shared hermes knowledge rides syncthing (~/.hermes-sync on every device);
  # symlink the shareable pieces into HERMES_HOME, keeping state.db, sessions
  # and config per-machine. Migrates any pre-declarative trial content once.
  # Bundled skills arrive from the store with 0555 dirs - chmod before rm and
  # normalize the synced copy so Hermes can manage skills after.
  home.activation.hermesSyncLinks = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "$HOME/.hermes-sync/memories" "$HOME/.hermes-sync/skills" "$HOME/.hermes"
    # normalize the synced copy first: a prior cp -a carried store 0555 modes
    # into it, and cp cannot overwrite files or write into read-only dirs
    run chmod -R u+rwX "$HOME/.hermes-sync/skills" "$HOME/.hermes-sync/memories"
    if [ -d "$HOME/.hermes/memories" ] && [ ! -L "$HOME/.hermes/memories" ]; then
      run cp -a "$HOME/.hermes/memories/." "$HOME/.hermes-sync/memories/"
      run chmod -R u+w "$HOME/.hermes/memories"
      run rm -rf "$HOME/.hermes/memories"
    fi
    if [ -d "$HOME/.hermes/skills" ] && [ ! -L "$HOME/.hermes/skills" ]; then
      run cp -a "$HOME/.hermes/skills/." "$HOME/.hermes-sync/skills/"
      run chmod -R u+w "$HOME/.hermes/skills"
      run rm -rf "$HOME/.hermes/skills"
    fi
    run chmod -R u+rwX "$HOME/.hermes-sync/skills" "$HOME/.hermes-sync/memories"
    if [ -f "$HOME/.hermes/SOUL.md" ] && [ ! -L "$HOME/.hermes/SOUL.md" ]; then
      run mv "$HOME/.hermes/SOUL.md" "$HOME/.hermes-sync/SOUL.md"
    fi
    [ -e "$HOME/.hermes-sync/SOUL.md" ] || run touch "$HOME/.hermes-sync/SOUL.md"
    run ln -sfn "$HOME/.hermes-sync/memories" "$HOME/.hermes/memories"
    run ln -sfn "$HOME/.hermes-sync/skills" "$HOME/.hermes/skills"
    run ln -sfn "$HOME/.hermes-sync/SOUL.md" "$HOME/.hermes/SOUL.md"
  '';

  sops.secrets = {
    # KEY=value lines for the hermes gateway (launchd has no direnv):
    # JUSPAY_API_KEY=<grid key>
    "hermes/env" = { };
    "tokens/ai/freeai" = { };
    "tokens/ai/gemini" = { };
    "tokens/ai/openai" = { };
    "tokens/ai/openrouter" = { };
    "tokens/ai/opencode-zen" = { };
    "tokens/github" = { };
    "tokens/cachix" = { };
    "ssh/private" = {
      path = "${config.home.homeDirectory}/.ssh/id_ed25519";
      mode = "0600";
    };
    "ssh/office" = {
      path = "${config.home.homeDirectory}/.ssh/id_ed25519_work";
      mode = "0600";
    };
    "syncthing/jp-mbp/password" = { };
    "syncthing/jp-mbp/cert" = { };
    "syncthing/jp-mbp/key" = { };
    "naste/user" = {
      sopsFile = "${flake}/secrets/server.yaml";
    };
    "naste/pass" = {
      sopsFile = "${flake}/secrets/server.yaml";
    };
    "bitbucket/url" = {
      sopsFile = "${flake}/secrets/server.yaml";
    };
    "bitbucket/username" = {
      sopsFile = "${flake}/secrets/server.yaml";
    };
    "bitbucket/token" = {
      sopsFile = "${flake}/secrets/server.yaml";
    };
    # office keys
    "private-keys/jp-key" = {
      sopsFile = "${flake}/secrets/office.yaml";
    };
  };

  programs.naste-client.private = {
    userFile = config.sops.secrets."naste/user".path;
    passFile = config.sops.secrets."naste/pass".path;
  };

  home.sessionVariables = {
    OPENAI_API_BASE = "https://api.githubcopilot.com";
    OPENAI_API_KEY = "$(cat ${config.sops.secrets."tokens/ai/openai".path})";
    OPENROUTER_API_KEY = "$(cat ${config.sops.secrets."tokens/ai/openrouter".path})";
    OPENCODE_API_KEY = "$(cat ${config.sops.secrets."tokens/ai/opencode-zen".path})";
    FREEAI_API_KEY = "$(cat ${config.sops.secrets."tokens/ai/freeai".path})";
    GEMINI_API_KEY = "$(cat ${config.sops.secrets."tokens/ai/gemini".path})";
    GITHUB_TOKEN = "$(cat ${config.sops.secrets."tokens/github".path})";
    JUSPAY_API_KEY = "$(cat ${config.sops.secrets."private-keys/jp-key".path})";

    CACHIX_AUTH_TOKEN = "$(cat ${config.sops.secrets."tokens/cachix".path})";
  };

  # comes from homeModules.editor
  nvix.variant = "full";
  ndots.ai.mcp.workServers = true;
  # natalie db is per-machine (/.natalie stignored); jp-mbp additionally
  # rides iCloud via the Obsidian container, so it stays the only
  # iCloud-connected Mac running natalie - Apple devices are read-only
  ndots.ai.mcp.natalie = true;

  # role routing: heavy models plan/review, cheap ones explore, sonnet
  # executes against the spec (small-model edits only pay off with a
  # precise plan plus a different-family reviewer - see the role table
  # in s-ai's opencode module)
  s-ai.agents.opencode.models = {
    main = "juspay/glm-latest";
    planner = "juspay/claude-opus-4-6";
    reviewer = "juspay/gemini-3.1-pro";
    executor = "juspay/claude-sonnet-4-6";
    explorer = "juspay/glm-flash-experimental";
  };

  # Color override for tmux plugin
  programs.tmux.plugins = [
    {
      plugin = pkgs.tmuxPlugins.minimal-tmux-status;
      extraConfig = ''
        set -g @minimal-tmux-bg "#${config.lib.stylix.colors.base01}"
        set -g @minimal-tmux-fg "#${config.lib.stylix.colors.base06}"
      '';
    }
  ];
  # git override for my personal/work email setup
  programs.git = {
    settings = {
      user = {
        name = host.fullname;
        email = host.email;
      };
      core.sshCommand = "ssh -i ~/.ssh/id_ed25519 -o IdentitiesOnly=yes";
    };
    includes = [
      {
        condition = "gitdir:~/work/bitbucket/";
        contents = {
          user.name = jp.fullname;
          user.email = "${jp.username}@juspay.in";
          core.sshCommand = "ssh -i ~/.ssh/id_ed25519_work -o IdentitiesOnly=yes";
        };
      }
    ];
  };

  # Allow nix flake fetcher to find the work SSH key regardless of directory.
  # Nix's internal git fetcher doesn't use git's core.sshCommand (which is
  # gated behind gitdir:~/work/bitbucket/), so without this Host block it
  # has no key to offer and gets Permission denied.
  programs.ssh.settings = {
    "ssh.bitbucket.juspay.net" = {
      identityFile = "~/.ssh/id_ed25519_work";
      identitiesOnly = true;
    };
  };

  # Patch Zen bundle ID so Kandji MDM profile (targeting app.zen-browser.zen) doesn't match.
  # This prevents enterprise extension blocking from taking effect.
  #
  # nixpkgs 26.05 wrapFirefox has a bug: the buildCommand heredoc doesn't quote
  # ${browser.applicationName}, so "Zen Browser (Beta)" (with parentheses) causes
  # a bash syntax error when eval'd. We fix the unquoted references and pass
  # policies through the wrapper (the HM module skips policies when
  # unwrappedPackage is set).
  programs.zen-browser = {
    unwrappedPackage =
      flake.inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.beta-unwrapped.overrideAttrs
        (oldAttrs: {
          postInstall = (oldAttrs.postInstall or "") + ''
            /usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier app.zen-browser.zen-oss" \
              "$out/Applications/Zen Browser (Beta).app/Contents/Info.plist"
            ln -sf zen "$out/Applications/Zen Browser (Beta).app/Contents/MacOS/zen-beta"
          '';
        });
    package =
      (pkgs.wrapFirefox config.programs.zen-browser.unwrappedPackage {
        inherit (config.programs.zen-browser) extraPrefs extraPrefsFiles nativeMessagingHosts;
        extraPolicies = config.programs.zen-browser.policies;
        icon = "zen-browser";
      }).overrideAttrs
        (old: {
          # Fix nixpkgs wrapFirefox bug: unquoted "Zen Browser (Beta)" in buildCommand.
          # Replace the single unquoted $out path with a quoted version.
          buildCommand =
            builtins.replaceStrings
              [ "touch $out/Applications/Zen Browser (Beta).app" ]
              [ "touch \"$out/Applications/Zen Browser (Beta).app\"" ]
              old.buildCommand;
        });
  };

  # Safari & system default search engine
  targets.darwin.search = "DuckDuckGo";

  # IINA shares programs.mpv: ~/.config/mpv/mpv.conf is read directly via
  # useUserDefinedConfDir below, so nix mpv config changes hit both players.
  # IINA forces vo=libmpv after mpv init, so vo=gpu-next is ignored there.
  # Bindings can't ride along in mpv.conf (IINA forces input-conf to its
  # preset), so the preset is stock IINA bindings + vim keys from
  # programs.mpv.bindings. Baseline snapshotted from
  # iina/config/iina-default-input.conf (edit via nix only - GUI edits to the
  # preset would drift against home-manager on next activation).
  home.file."Library/Application Support/com.colliderli.iina/input_conf/nikhil.conf".text =
    builtins.readFile ./iina-default-input.conf
    + "\n"
    + lib.concatStringsSep "\n" (
      lib.mapAttrsToList (key: action: "${key} ${action}") config.programs.mpv.bindings
    )
    + "\n";

  targets.darwin.defaults."com.colliderli.iina" = {
    currentInputConfigName = "nikhil";
    # useUserDefinedConfDir is gated behind IINA's "advanced settings"
    enableAdvancedSettings = true;
    useUserDefinedConfDir = true;
    userDefinedConfDir = "~/.config/mpv/";
    # mpv's keepaspect-window=no (in the shared mpv.conf) doesn't reach IINA:
    # it renders via vo=libmpv and manages its NSWindow itself, so the free
    # resize needs IINA's own aspect unlock (video still letterboxes via
    # keepaspect, which IINA forces)
    unlockWindowAspectRatio = true;
  };

  targets.darwin.defaults."com.apple.Safari" = {
    AutoOpenSafeDownloads = false;
    IncludeDevelopMenu = true;
    ShowOverlayStatusBar = true;
    SearchProviderShortName = "DuckDuckGo";
    "WebKitPreferences.developerExtrasEnabled" = true;
  };

  stylix.targets.fzf.enable = false;
  # Kitty terminal override
  programs.kitty = {
    font.size = lib.mkForce 16;
  };

  # KiwiDesk test: uncomment with the jankyborders import above
  # services.jankyborders.settings.active_color = "0xff${config.lib.stylix.colors.base06}";

  home.shellAliases.icloud = "cd \"$HOME/Library/Mobile Documents/com~apple~CloudDocs\"";

  # Link ~/.notes -> Obsidian's iCloud container for iPhone/iOS vault access.
  # Obsidian iOS looks for vaults in iCloud.md.obsidian/Documents/, not general iCloud Drive.
  # Syncthing watches the real path (see override above), so Linux machines still sync.
  home.activation.icloudNotesLink = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    iCloudNotes="$HOME/Library/Mobile Documents/iCloud~md~obsidian/Documents/notes"
    run mkdir -p "$iCloudNotes"
    if [ -e "$HOME/.notes" ] && [ ! -L "$HOME/.notes" ]; then
      run cp -a "$HOME/.notes/." "$iCloudNotes/"
      run rm -rf "$HOME/.notes"
    fi
    run ln -sfn "$iCloudNotes" "$HOME/.notes"
  '';

  # Telegram theming via stylix, using walogram package
  home.activation.tg-theme = lib.hm.dag.entryAfter [ "" ] ''
    run ${
      lib.getExe (
        pkgs.putils.walogram.override {
          image = "${config.stylix.image}";
          colors = (
            with config.lib.stylix.colors;
            ''
              color0="#${base00}"
              color1="#${base01}"
              color2="#${base02}"
              color3="#${base03}"
              color4="#${base04}"
              color5="#${base05}"
              color6="#${base06}"
              color7="#${base07}"
              color8="#${base08}"
              color9="#${base09}"
              color10="#${base0A}"
              color11="#${base0B}"
              color12="#${base0C}"
              color13="#${base0D}"
              color14="#${base0E}"
              color15="#${base0F}"
            ''
          );
        }
      )
    }
  '';
}
