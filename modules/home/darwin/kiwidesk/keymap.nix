# The default keymap + settings block, as a module: contributes
# `kiwidesk.initLuaBase`, which default.nix layers under the user's
# initLua and above the local.lua bridge.
{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.kiwidesk;
  # The one chord the whole map is built on: ctrl+opt+cmd, produced
  # by the Hyperkey app (tap caps = esc, hold caps = this chord).
  # KiwiDesk's own hyper key is NOT used - it would take caps over
  # completely (hidutil -> F18) and kill tap-esc.
  mod = "ctrl+opt+cmd";

  # one chord -> one Lua line; body is any Lua expression/statement
  bind = chord: body: ''KiwiDesk.bind("${chord}", function() ${body} end)'';
  # a { key = body; } table -> one Lua line each, all under one chord prefix
  binds =
    prefix: entries:
    lib.concatStringsSep "
" (lib.mapAttrsToList (k: v: bind "${prefix}${k}" v) entries);
  # a { key = body; } table -> one ["key"] = function() body end
  # line each, for define_layer tables
  layerBinds =
    entries:
    lib.concatStringsSep "
" (lib.mapAttrsToList (k: v: ''["${k}"] = function() ${v} end,'') entries);
  # 5.0 added move_to_display_last_and_follow: proper "send window to the
  # other screen and follow" replaces the desktop 1<->2 toggle hack
  moveDisplay = "KiwiDesk.move_to_display_last_and_follow()";

  # kbd backlight step; clamped 0..1 so a press at 0 never feeds kblight a negative
  kbStep =
    op:
    ''KiwiDesk.exec([[sh -c 'b=${lib.getExe pkgs.kblight}; j=${lib.getExe pkgs.jq}; $b "$($b get | $j ". ${op} 0.25 | if . < 0 then 0 elif . > 1 then 1 else . end")"']])'';

  # every special-layer exit: back to the default layer with the
  # hammerspoon pill cleared
  layerOff = ''KiwiDesk.switch_layer("default"); KiwiDesk.exec("open -g hammerspoon://kw-layer-off")'';

  # 1..9: <verb>(n) under mod (+extra), one line per digit
  digitBinds =
    verb: extra:
    lib.concatStringsSep "
" (
      builtins.genList (
        i:
        let
          n = toString (i + 1);
        in
        bind "${mod}+${extra}${n}" "KiwiDesk.${verb}(${n})"
      ) 9
    );

  keymap = # lua
    ''
      -- m toggles the two workhorse layouts; other layouts ride
      -- the mod+s picker panel
      KiwiDesk.set_mode_cycle({ "bsp", "monocle" })
      KiwiDesk.set_mode_cue(false)
      -- bsp keeps the stock 10pt gaps; monocle shares them (no
      -- maximize, so it keeps the tiled inset instead of going
      -- edge-to-edge), so no gap juggling on mod+m
      KiwiDesk.set_gap_global(10)
      monocle.set_maximize_windows(false)
      -- Space switches: instant, nothing drawn over the windows
      KiwiDesk.set_space_transition("none")
      KiwiDesk.set_space_scroll_transition("none")

      -- thinner than the default 5pt focus border
      border.set_width(2)

      -- tiny layout floor so slots can shrink freely; an app's own
      -- minimum still plates it (kitty ~773pt), no setting moves that
      KiwiDesk.set_min_window_size(50, 50)

      -- Endflux-Minimal look by Endflux (CC BY 4.0),
      -- kiwidesk.kiwicanopy.com/looks/#look-endflux-minimal,
      -- recolored from the stylix palette; glass off for flat bars
      kiwishelf.set_thickness(24)
      kiwishelf.set_item_gap(6)
      kiwishelf.set_outer_margin(8)
      kiwishelf.set_fill_fade(25)
      kiwishelf.set_reading_contrast(3.2)
      kiwishelf.set_liquid_glass(false)
      kiwishelf.set_background_style("boxed")
      kiwishelf.set_background_fit("full")
      kiwishelf.set_border(true)
      kiwishelf.set_corner_roundness(100)
      kiwishelf.set_highlight_width(1)
      kiwishelf.set_icon_source("app_font")
      kiwishelf.set_font_family("Roboto")
      kiwishelf.set_font_weight(500)
      kiwishelf.set_tint_hub_and_plates(true)
      kiwishelf.set_pocket_edge("bottom")
      kiwishelf.set_pocket_position(100)
      space_bar.set_edge("bottom")
      app_bar.set_edge("bottom")
      kiwishelf.set_alignment("center")
      app_bar.set_active_indicator("outline")
      KiwiDesk.set_gap_global(8)
      animations.set_duration(200)
      animations.set_expand_duration(750)
      animations.set_reveal_duration(300)
      animations.set_scroll_duration(150)
      kiwishelf.set_fill_color("#${config.lib.stylix.colors.base00}EF")
      kiwishelf.set_item_color("#${config.lib.stylix.colors.base05}")
      kiwishelf.set_active_item_color("#${config.lib.stylix.colors.base06}")
      kiwishelf.set_highlight_color("#${config.lib.stylix.colors.base01}ED")
      kiwishelf.set_hover_fill_color("#${config.lib.stylix.colors.base08}80")
      kiwishelf.set_hover_item_color("#${config.lib.stylix.colors.base07}")
      kiwishelf.set_border_color("#${config.lib.stylix.colors.base03}")
      kiwishelf.set_group_badge_color("#${config.lib.stylix.colors.base02}C5")
      kiwishelf.set_group_badge_text_color("#${config.lib.stylix.colors.base05}")
      space_bar.set_focused_item_color("#${config.lib.stylix.colors.base09}F7")
      space_bar.set_focused_highlight_color("#${config.lib.stylix.colors.base07}DE")
      pocket.set_color("#${config.lib.stylix.colors.base07}")
      border.set_focused_color("#${config.lib.stylix.colors.base06}")
      border.set_unfocused_color("#${config.lib.stylix.colors.base03}CC")

      -- yabai parity: hover-focus + pointer-warp
      mouse.set_hover_focus(true)
      mouse.set_follows_focus(true)

      -- drag&drop on
      drag.set_drop_zone_enabled(true)
      drag.set_ghost_enabled(true)

      -- maximize follows focus instead of ending, so agent-spawned
      -- windows keep the maximized window tracking focus
      maximize.set_follow_focus(true)

      -- panels: tinted by the shelf fill over solid .regularMaterial -
      -- clear glass washed the tint out to unreadable, and untinted
      -- left KiwiHub's selection in the stock kiwi green
      KiwiDesk.set_shortcut_panel_liquid_glass(false)
      kiwishelf.set_tint_hub_and_plates(true)
      -- glass ON for the bars: off renders them fully transparent on
      -- this macOS, not the flat fill the docs describe
      kiwishelf.set_liquid_glass(true)
      -- KiwiHub selection keys (j/k every side, h/l on the View side)
      kiwihub.set_key("down", "ctrl+j")
      kiwihub.set_key("up", "ctrl+k")
      kiwihub.set_key("down", "ctrl+n")
      kiwihub.set_key("up", "ctrl+p")
      kiwihub.set_key("left", "ctrl+h")
      kiwihub.set_key("right", "ctrl+l")

      -- Space Bar hidden until mod+w reveals it over the windows
      -- ("always" visibility can never hide, which is why toggle_reveal
      -- did nothing). No reserve: a hidden bar's strip stays carved out
      -- of layouts otherwise, which is why bsp's bottom gap was 21pt
      -- against 10pt sides
      space_bar.set_visibility("hidden")
      space_bar.set_reserve(false)
      -- app bar floats over the windows too; no strip carved out while
      -- it reveals (a shared edge frees it only when both reserve nothing)
      app_bar.set_reserve(false)
      -- 5.0 bar rework: no more Space dots, an outline marks the active
      -- one, empty ones stay out of the way
      space_bar.set_active_indicator("outline")
      space_bar.set_hide_empty(true)
      monocle.set_app_bar_visibility("hidden")
      scroll.set_app_bar_visibility("hidden")

      -- float rules: yabai era's unmanaged apps by bundle id
      float_rules = {
        "com.apple.systempreferences",
        "com.apple.calculator",
        "com.apple.finder",
        "com.apple.mail",
        "com.apple.MobileSMS",
        "com.apple.FaceTime",
        "com.apple.iCal",
        "com.apple.weather",
        "com.apple.Passwords",
        "com.apple.ScreenSharing",
        "io.mpv",
        "com.colliderli.iina",
        "net.whatsapp.WhatsApp",
        "com.sertacozercan.Kaset",
        "com.openai.chat",
        "ch.protonvpn.mac",
        "com.objective-see.lulu",
        "io.tailscale.ipn.macos",
        "com.sindresorhus.Gifski",
        "com.dwarvesv.minimalbar",
      }

      -- iPhone Mirroring: unmanaged (ignore, not float) - KiwiDesk draws no
      -- focus border on it and leaves its frame and z-order alone
      ignore_rules = {
        "com.apple.ScreenContinuity",
      }

      -- mod+shift+n/p: move the focused window to the next/prev Space
      -- on its screen and follow. get_state answers a plain Lua table
      -- now, so the old sh+jq neighbour computation is gone; the row
      -- is the active Space's own screen (and area, on a split one),
      -- wrapping the way focus_space_next does
      local function move_space(step)
        local s = KiwiDesk.get_state()
        local cur
        for _, sp in ipairs(s.spaces) do
          if sp.id == s.active_space then cur = sp end
        end
        if cur == nil then return end
        local row = {}
        for _, sp in ipairs(s.spaces) do
          if sp.display == cur.display and sp.area == cur.area then
            row[#row + 1] = sp
          end
        end
        local idx
        for i, sp in ipairs(row) do
          if sp.id == cur.id then idx = i end
        end
        if idx == nil then return end
        local target = row[((idx - 1 + step) % #row) + 1]
        if target.id ~= cur.id then
          KiwiDesk.move_to_space_and_follow(target.id)
        end
      end

      -- special layer shift+D: delete the focused Space only when it
      -- has no windows; lands on the history-back Space after. 6.x
      -- delete_space rehomes windows to the fallback Space, but the
      -- empty-guard keeps a stray shift+D from scattering them
      local function delete_space_if_empty()
        local s = KiwiDesk.get_state()
        for _, sp in ipairs(s.spaces) do
          if sp.id == s.active_space then
            if #sp.windows == 0 then
              KiwiDesk.delete_space(sp.id)
              KiwiDesk.focus_space_back()
            end
            return
          end
        end
      end

      -- mod chord: focus, move, launch, spaces, bars, pockets, layers
      ${binds "${mod}+" {
        h = ''KiwiDesk.focus("left")'';
        j = ''KiwiDesk.focus("down")'';
        k = ''KiwiDesk.focus("up")'';
        l = ''KiwiDesk.focus("right")'';
        q = "KiwiDesk.close_window()";
        n = "KiwiDesk.focus_space_next()";
        p = "KiwiDesk.focus_space_previous()";
        "0" = "KiwiDesk.focus_space_back()";
        z = "KiwiDesk.undo_layout()";
        space = "KiwiDesk.focus_display_last()";
        m = "KiwiDesk.cycle_mode()";
        s = ''kiwihub.show("view")'';
        o = ''kiwihub.show("windows")'';
        slash = ''kiwihub.show("windows")'';
        apostrophe = "KiwiDesk.pocket()";
        w = "space_bar.toggle_reveal(); pcall(app_bar.toggle_reveal)";
        "return" = ''KiwiDesk.focus_or_spawn("net.kovidgoyal.kitty")'';
      }}

      -- mod+shift: swap, window state, pocket add
      ${binds "${mod}+shift+" {
        h = ''KiwiDesk.swap("left")'';
        j = ''KiwiDesk.swap("down")'';
        k = ''KiwiDesk.swap("up")'';
        l = ''KiwiDesk.swap("right")'';
        f = "KiwiDesk.toggle_floating()";
        a = "KiwiDesk.toggle_sticky()";
        m = "KiwiDesk.toggle_maximized()";
        v = "kiwivision.toggle()";
        # omniwm-trial carryover: Hyper+Shift+O toggled Overview there;
        # kiwihub.show is itself a toggle (closes the side if it is open)
        o = ''kiwihub.show("desktops")'';
        apostrophe = "KiwiDesk.toggle_pocket_window()";
        z = "KiwiDesk.redo_layout()";
        "0" = "KiwiDesk.focus_space_forward()";
        n = "move_space(1)";
        p = "move_space(-1)";
        space = moveDisplay;
      }}

      -- special layer entry: switch_layer + the floating pill
      -- (bottom right; the Space Bar item stays, no way to hide it)
      ${bind "${mod}+semicolon" ''KiwiDesk.switch_layer("special"); KiwiDesk.exec("open -g 'hammerspoon://kw-layer-on?label=SPECIAL'")''}

      -- 1..9 focus a Space; shift+1..9 move the window and follow
      -- (keymap.nix tables above are joined with these)
      ${digitBinds "focus_space" ""}
      ${digitBinds "move_to_space_and_follow" "shift+"}

      -- special layer (mod+;): hjkl resize, shift+hjkl nudge
      -- floats, c center, ,/. (</>) kbd backlight,
      -- p the pocket list, esc/return exit. Layers match bare
      -- keys only, so release caps after mod+; or ,/. and esc
      -- won't fire
      KiwiDesk.define_layer("special", {
      ${layerBinds {
        h = ''KiwiDesk.resize("x", -50)'';
        l = ''KiwiDesk.resize("x", 50)'';
        j = ''KiwiDesk.resize("y", -50)'';
        k = ''KiwiDesk.resize("y", 50)'';
        "shift+h" = ''KiwiDesk.move_floating("x", -40)'';
        "shift+l" = ''KiwiDesk.move_floating("x", 40)'';
        "shift+j" = ''KiwiDesk.move_floating("y", 40)'';
        "shift+k" = ''KiwiDesk.move_floating("y", -40)'';
        # d opens the Mission Control-like hub, then drops the layer.
        # mod+d and Cmd+d collide with app hotkeys, so the layer is
        # the only entry point: mod+; then d
        d = ''kiwihub.show("desktops"); ${layerOff}'';
        # shift+D deletes the focused Space when it has no windows
        "shift+d" = "delete_space_if_empty(); ${layerOff}";
        # neru cursor modes ride the layer as their leader: g grid,
        # shift+g recursive grid, b bisect, s scroll (hints = mod+f
        # direct, it is the frequent one)
        g = ''KiwiDesk.exec("${lib.getExe pkgs.neru} grid"); ${layerOff}'';
        "shift+g" = ''KiwiDesk.exec("${lib.getExe pkgs.neru} recursive_grid"); ${layerOff}'';
        b = ''KiwiDesk.exec("${lib.getExe pkgs.neru} bisect"); ${layerOff}'';
        s = ''KiwiDesk.exec("${lib.getExe pkgs.neru} scroll"); ${layerOff}'';
        # neru vim mode = screen-text tool: v = focused window, shift+v =
        # whole desktop (OCR capture). Use for selecting/copying text in
        # non-editable places; daily field editing stays with uvim (AX
        # writes, faster and exact) - neru vim felt clunky for typing
        v = ''KiwiDesk.exec("${lib.getExe pkgs.neru} vim"); ${layerOff}'';
        "shift+v" = ''KiwiDesk.exec("${lib.getExe pkgs.neru} vim --capture-scope screen"); ${layerOff}'';
        # layout snapshot: w writes the live arrangement (gaps, modes,
        # window positions, space list) to the "quick" profile, shift+w
        # loads it back. Profiles also auto-load per screen setup
        w = ''KiwiDesk.save_profile("quick"); ${layerOff}'';
        "shift+w" = ''KiwiDesk.load_profile("quick"); ${layerOff}'';
        c = "KiwiDesk.center_floating()";
        # the list's bare up/down/Return/Esc need the default layer
        p = "pocket.toggle_list(); ${layerOff}";
        comma = kbStep "-";
        period = kbStep "+";
        "shift+comma" = kbStep "-";
        "shift+period" = kbStep "+";
        "return" = layerOff;
        "escape" = layerOff;
      }}
      })

      -- trackpad gestures (5.0): compose with the Hyperkey chord so
      -- hold caps + gesture does what the keys do, no second modifier
      -- scheme to learn. bare (no keys) gestures fire without caps.
      gesture.bind("drag", "${mod}", "move")
      gesture.bind("drag", "${mod}+shift", "resize")
      -- the panel's ⌃⌥ gesture rows on the Hyperkey chord: wheel walks
      -- the window list, 3-finger up is the Desktop overview (sides stay
      -- focus, down stays focus down), 4-finger pinch the window switcher
      gesture.bind("swipe3", "${mod}", {
        left_right = "focus",
        up = 'kiwihub.show("desktops")',
        down = 'KiwiDesk.focus("down")',
      })
      gesture.bind("wheel", "${mod}", "walk")
      gesture.bind("pinch_together4", "${mod}", 'kiwihub.show("windows")')
      -- taps bind Lua since 6.x, not action names
      gesture.bind("tap3", "", function() KiwiDesk.focus_space_last() end)
    '';

in
{
  options.kiwidesk = {
    defaultKeymap = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        The yabai/skhd-parity keymap: ctrl+opt+cmd chords (caps
        via the Hyperkey app), hjkl focus, shift+hjkl swap, 1-9
        spaces, n/p cycle, 0 history-back (shift+0 forward), space
        toggles displays, q closes, z/shift+z undo/redo layout, m
        cycles bsp/monocle (both with the 10pt gaps), s the view
        picker, o the window switcher, ; the special layer (resize, nudge,
        center, ,/. (</>) kbd backlight, p the pocket list), shift+f/a/m/v/o float/sticky/maximize/vision/Desktop overview,
        w the bars (both), ' pocket, / the window
        switcher. Also sets a 2pt focus border and the float rules.
      '';
    };

    initLuaBase = lib.mkOption {
      type = lib.types.lines;
      default = "";
      internal = true;
      description = "Lua this module ships; default.nix layers it.";
    };
  };

  config.kiwidesk.initLuaBase = lib.mkIf cfg.defaultKeymap keymap;
}
