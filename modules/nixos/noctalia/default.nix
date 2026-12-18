{
  inputs,
  flake,
  pkgs,
  config,
  ...
}:
{
  # compositor + session registration + xdg-desktop-portal-umbriel
  imports = [
    inputs.umbriel.nixosModules.default
    inputs.luciole.nixosModules.default
    inputs.noctalia-greeter.nixosModules.default
  ];

  # binaries from the flake; umbriel + portal are cached on
  # noctalia.cachix.org. The daemon must trust that cache before the
  # build that switches to it (substituters only activate with the new
  # generation) - see the seeding note in caches.nix.
  programs.umbriel.enable = true;

  # services the shell's wifi/bt/battery/power-profile widgets read
  # (mirrors the noctalia nixos module's recommendedServices)
  networking.networkmanager.enable = true;
  hardware.bluetooth.enable = true;
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # audio: every noctalia sound feature (volume, media keys, per-app
  # volume, spectrum visualizer) rides PipeWire + WirePlumber
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };
  security.rtkit.enable = true;

  # secret service: keyring for app/VPN credentials (noctalia's
  # secret-service integration and any libsecret consumer)
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.login.enableGnomeKeyring = true;
  security.pam.services.greetd.enableGnomeKeyring = true;

  # graphical login: Noctalia's greetd screen (mirrors the shell's
  # palette, wallpaper, and font) - the module wires greetd itself
  services.displayManager.noctalia-greeter = {
    enable = true;
    # let the session push its stylix-derived palette + wallpaper to the
    # greeter without a polkit prompt each time
    passwordless-sync-users = [ "niksingh710" ];
  };

  # native file manager; doubles as the Open/Save FileChooser portal
  programs.luciole.enable = true;
  xdg.portal.extraPortals = [ config.programs.luciole.package ];
  xdg.portal.config.common."org.freedesktop.impl.portal.FileChooser" = [
    "luciole"
    "gtk"
  ];

  # capslock -> hyper: Ctrl+Alt+Super while held, Esc on tap. The linux
  # twin of the Hyperkey app on darwin - every keybind below rides the
  # same chord KiwiDesk uses (ctrl+opt+cmd), so the ZMK keyboard's chords
  # land identically on both machines.
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main.capslock = "overload(hyper, esc)";
        # empty body: the layer exists only to attach C-A-M to every key
        # while it is held
        "hyper:C-A-M" = { };
      };
    };
  };

  # umbriel and its portal are prebuilt here; the system substituters
  # must carry the same public key the flake-level nixConfig has
  nix.settings = {
    substituters = [ "https://noctalia.cachix.org" ];
    trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  # user side: upstream option-defining modules for programs.umbriel and
  # programs.noctalia, the ndots settings module, and the desktop user
  # stack - mirroring modules/darwin/sharedModules.nix (terminal comes
  # via the host's user imports)
  home-manager.sharedModules = [
    inputs.umbriel.homeModules.default
    inputs.noctalia.homeModules.default
    flake.homeModules.noctalia
    flake.homeModules.packages
    flake.homeModules.mpv
    flake.homeModules.zathura
    flake.homeModules.browser
  ];
}
