# Noctalia desktop (github.com/noctalia-dev) for linux hosts: the Umbriel
# compositor + Noctalia shell pairing. Keybinds mirror the KiwiDesk keymap
# on darwin (modules/home/darwin/kiwidesk/keymap.nix) so both machines feel
# the same, including the mod chord itself: KiwiDesk's ctrl+opt+cmd is
# Ctrl+Alt+Super here (capslock remaps to it via keyd in the nixos module,
# and the ZMK keyboard's chords arrive as the same modifiers).
#
# hjkl focus, shift+hjkl swap, n/p spaces, mod+m layout cycle, mod+s
# overview, mod+o window spread, ' the scratchpad (KiwiDesk pocket).
# Umbriel has no undo/redo layout actions (KiwiDesk mod+z) and no vision
# equivalent; everything else maps. The whole keybinds table replaces the
# packaged defaults, so media keys are routed through noctalia's IPC here
# (OSDs show, and the keys work while the session is locked).
{
  lib,
  pkgs,
  ...
}:
let
  # the hyper chord; every bind below uses it instead of Umbriel's "Mod"
  hyper = "Ctrl+Alt+Super";
  ws = i: "workspace-switch --index ${toString i}";
  wsMove = i: "window-move-to-workspace --index ${toString i}";
in
{
  programs.umbriel = {
    enable = true;
    settings = {
      # binds ride the Ctrl+Alt+Super chord, so bare Super is free for
      # the launcher (keyd's caps layer can't fire modifier-only binds)
      general.mod_key = "Super";
      general.autostart = [ "noctalia" ];
      # KiwiDesk's bsp keeps a 10pt gap; monocle maximizes edge-to-edge
      layout.gap = 10;
      # app maximize buttons (title bars, double-click) fill edge-to-edge
      # like the monocle feel instead of column-maximizing
      layout.client_maximize = "edges";

      keybinds = {
        "Super" = {
          action = "spawn noctalia msg panel-toggle launcher";
          repeat = false;
        };
        "${hyper}+Return" = "spawn kitty";
        "${hyper}+Q" = "window-close";
        "${hyper}+Escape" = "session-quit";

        # hjkl focus / shift+hjkl swap (KiwiDesk mod chord)
        "${hyper}+H" = "window-focus-left";
        "${hyper}+J" = "window-focus-down";
        "${hyper}+K" = "window-focus-up";
        "${hyper}+L" = "window-focus-right";
        "${hyper}+Shift+H" = "window-swap-left";
        "${hyper}+Shift+J" = "window-swap-down";
        "${hyper}+Shift+K" = "window-swap-up";
        "${hyper}+Shift+L" = "window-swap-right";

        # spaces: n/p cycle, shift+n/p move, 0 history-back,
        # space toggles displays (KiwiDesk mod chord)
        "${hyper}+N" = "workspace-next";
        "${hyper}+P" = "workspace-previous";
        "${hyper}+Shift+N" = "window-move-to-workspace-next";
        "${hyper}+Shift+P" = "window-move-to-workspace-previous";
        "${hyper}+0" = "workspace-focus-last";
        "${hyper}+Space" = "output-focus-next";

        # mod+m gives the KiwiDesk monocle feel edge-to-edge - Umbriel has
        # no monocle layout, maximize-to-edges is the visual twin
        "${hyper}+M" = "window-toggle-maximize-to-edges";
        # shift+m cycles the tiling layouts (dwindle<->master here)
        "${hyper}+Shift+M" = "workspace-set-layout toggle dwindle master";

        # shift+f/a/m: float/sticky/maximize (KiwiDesk mod chord)
        "${hyper}+F" = "window-toggle-floating";
        "${hyper}+A" = "window-toggle-pinned";

        # mod+s the view picker, mod+o the window switcher (kiwihub)
        "${hyper}+S" = "overview-toggle";
        "${hyper}+O" = "overview-toggle spread";

        # hyper+/ lists windows to focus (KiwiHub windows on darwin);
        # grid+MRU matches the picker feel
        "${hyper}+Slash" = "spawn noctalia msg window-switcher";

        # hyper+? lists the active keybinds (KiwiDesk has no equivalent)
        "${hyper}+Shift+Slash" = "cheatsheet-toggle";

        # ' the pocket (KiwiDesk toggle_pocket_window)
        "${hyper}+Apostrophe" = "scratchpad-toggle";
        "${hyper}+Shift+Apostrophe" = "window-toggle-scratchpad";

        # media/brightness through the shell so OSDs show and the keys
        # stay alive while the session is locked
        "XF86AudioRaiseVolume" = {
          action = "spawn noctalia msg volume-up";
          allow_when_locked = true;
        };
        "XF86AudioLowerVolume" = {
          action = "spawn noctalia msg volume-down";
          allow_when_locked = true;
        };
        "XF86AudioMute" = {
          action = "spawn noctalia msg volume-mute";
          allow_when_locked = true;
          repeat = false;
        };
        "XF86AudioPlay" = {
          action = "spawn noctalia msg media toggle";
          allow_when_locked = true;
          repeat = false;
        };
        "XF86AudioNext" = {
          action = "spawn noctalia msg media next";
          allow_when_locked = true;
        };
        "XF86AudioPrev" = {
          action = "spawn noctalia msg media previous";
          allow_when_locked = true;
        };
        "XF86MonBrightnessUp" = {
          action = "spawn noctalia msg brightness-up";
          allow_when_locked = true;
        };
        "XF86MonBrightnessDown" = {
          action = "spawn noctalia msg brightness-down";
          allow_when_locked = true;
        };
        "Print" = "spawn noctalia msg screenshot-region";
      }
      // (lib.listToAttrs (map (i: lib.nameValuePair "${hyper}+${toString i}" (ws i)) (lib.range 1 9)))
      // (lib.listToAttrs (
        map (i: lib.nameValuePair "${hyper}+Shift+${toString i}" (wsMove i)) (lib.range 1 9)
      ));
    };
  };

  # stylix owns the shell's theme (modules/noctalia/hm.nix target):
  # palette from base16 colors, polarity, opacity, fonts, and the wallpaper
  # from stylix.image - no theme settings here
  programs.noctalia.enable = true;
  # FIXME: drop when noctalia.cachix.org serves the flake's 5.8.x again -
  # it evicted every prebuilt, so use the nixpkgs build (cache.nixos.org)
  programs.noctalia.package = pkgs.noctalia;
  # KiwiHub windows on darwin: grid picker, most recently used first
  programs.noctalia.settings.shell.window_switcher = {
    style = "grid";
    mru = true;
  };
}
