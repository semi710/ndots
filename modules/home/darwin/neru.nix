# Neru (keyboard cursor control) - config as nix, rendered to TOML. Only
# overrides live here; Neru merges every absent key from its own defaults.
# The store symlink means `neru config set` / config init cannot write the
# file: tune here, redeploy, the activation hook reloads the daemon.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # mod = the Vorssaint caps chord (ctrl+opt+cmd); the kiwidesk special
  # layer (mod+;) is the leader for grid/bisect/scroll and the layout
  # snapshot - see modules/home/darwin/kiwidesk/keymap.nix
  # stylix gruvbox, so hints/grid match the desk (theme tokens drive
  # every mode's UI colors; light maps to gruvbox-light literals since
  # stylix speaks one scheme)
  c = config.lib.stylix.colors;
  neruConfig = {
    theme = {
      dark = {
        accent = "#4a4848";
        accent_alt = "#${c.base0C}";
        on_accent_alt = "#${c.base00}";
        surface = "#${c.base00}";
        text = "#${c.base05}";
      };
      light = {
        accent = "#b57614";
        accent_alt = "#427b58";
        on_accent_alt = "#fbf1c7";
        surface = "#ebdbb2";
        text = "#3c3836";
      };
    };
    hotkeys = {
      # whole-desktop hints: vision OCR scans every visible window,
      # searchable with /, where axtree stays focused-window only.
      # Focused-window axtree hints live in the KiwiDesk special
      # layer (mod+; then f) - mod+shift+f belongs to float toggle
      "Ctrl+Alt+Cmd+f" = "hints --action left_click --strategy vision --capture-scope screen";
      # [hotkeys] merges over defaults instead of replacing them - kill
      # the stock chords or they hijack Cmd+Shift+B/C/G/S globally
      "Primary+Shift+B" = "__disabled__";
      "Primary+Shift+C" = "__disabled__";
      "Primary+Shift+G" = "__disabled__";
      "Primary+Shift+S" = "__disabled__";
    };
    hints = {
      # system surfaces over the focused-window axtree scan (Homerow-style
      # menubar/dock/notification-center/mission-control coverage)
      include_menubar_hints = true;
      include_dock_hints = true;
      include_nc_hints = true;
      include_stage_manager_hints = true;
      detect_mission_control = true;
    };
  };
in
{
  xdg.configFile."neru/config.toml".source =
    (pkgs.formats.toml { }).generate "config.toml"
      neruConfig;

  # best-effort live reload: the daemon reads the file at start anyway, so
  # a failed reload (daemon mid-start, IPC busy) must not fail the deploy
  home.activation.neruConfigReload = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run sh -c '${lib.getExe pkgs.neru} config reload >/dev/null 2>&1 || true'
  '';

  # macOS login items are BTM state with no nix-darwin surface, so this
  # idempotent registration is the declarative owner. Best-effort: osascript
  # needs a GUI session and must not fail a headless deploy.
  home.activation.neruLoginItem = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run sh -c 'osascript -e "tell application \"System Events\" to if not (exists login item \"Neru\") then make login item at end with properties {path:\"$HOME/Applications/Home Manager Apps/Neru.app\", hidden:false}" >/dev/null 2>&1 || true'
  '';
}
