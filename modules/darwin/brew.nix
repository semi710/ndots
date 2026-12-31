{
  ...
}:
{
  # packages for darwin those are installed via homebrew
  homebrew = {
    casks = [
      "betterdisplay"
      "blip"
      # "cleanupbuddy" # vorssaint has cleanmymac
      # "element" # not needed at the moment
      "finetune"
      "fliqlo"
      "frankea/whisky/whisky"
      "google-gemini"
      # "homerow" # neru (nix) replaces it
      # "hyperkey" # vorssaint has hyperkey
      "imageoptim"
      "impactor"
      # "keycastr" # nix overlay (overlays/packages.nix) replaces it
      "localsend"
      "maccy" # vorssaint has clipboard (but maccy is best)
      "numi"
      "protonvpn"
      # "shottr"
      "sozercan/repo/kaset"
      "steam"
      "utm"
      "vorssaint"
      "whatsapp"
      "windows-app"
      "zulip"
      # "lulu"
    ];
    brews = [
      "tailscale"
    ];
    masApps = {
      # only mac apps supported not iOS one
      # "handmirror" = 1502839586; # vorssaint has camera preview
      "gifski" = 1351639930;
      # "gladys" = 1382386877; # vorssaint has drag drop
      # "amphetamine" = 937984704; # vorssaint has always on
    };
  };

  homebrew = {
    enable = true;
    onActivation = {
      # upgrade brews and non-auto-updating casks at activation; the
      # self-updating casks (whatsapp etc.) stay skipped unless greedy,
      # so their CDNs cannot fail the deploy
      upgrade = true;
      autoUpdate = true;
      cleanup = "zap";
      # Homebrew >= 4.5 requires --force-cleanup for brew bundle install --cleanup --zap
      extraFlags = [
        "--force-cleanup"
      ];
    };
    global.brewfile = true;
    # no greedyCasks: auto-update casks (whatsapp etc.) upgrade in-app; brew
    # chasing them on every activation just gambles the deploy on their CDN
  };
}
