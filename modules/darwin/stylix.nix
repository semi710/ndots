{
  flake,
  config,
  pkgs,
  ...
}:
let
  # captured from the darwin-level stylix config; sharedModules below
  # see home-manager's config, not this one
  wallpaper = config.stylix.image;
in
{
  # Stylix comes for nix-darwin and NixOs and home-manager.
  imports = [
    flake.inputs.stylix.darwinModules.stylix

    (flake + /modules/home/stylix/config.nix)
  ];

  home-manager.sharedModules = [
    { stylix.enableReleaseChecks = false; }
    {
      # stylix's rofi module sets programs.rofi.font, renamed to
      # programs.rofi.settings.font in home-manager; no host uses the target
      # (darwin has no rofi, hyprland self-themes it) so drop the module
      # until stylix catches up
      disabledModules = [ "${flake.inputs.stylix}/modules/rofi/hm.nix" ];
    }
    (
      { lib, ... }:
      {
        # darwin stylix derives the palette from the image but never
        # applies it as the desktop picture; desktoppr sets every display
        home.activation.setWallpaper = lib.hm.dag.entryAfter [
          "writeBoundary"
        ] ''${pkgs.desktoppr}/bin/desktoppr "${wallpaper}"'';
      }
    )
  ];
}
