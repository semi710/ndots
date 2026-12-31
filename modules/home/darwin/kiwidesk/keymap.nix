# The default keymap + settings block, as a module: contributes
# `programs.kiwidesk.settings/bindings/layers` plus a small
# `kiwidesk.initLuaBase` (float rules, helper functions, gestures)
# that default.nix layers under the user's initLua and above the
# local.lua bridge.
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
  c = config.lib.stylix.colors;

  # kbd backlight step; clamped 0..1 so a press at 0 never feeds kblight a negative
  kbStep =
    op:
    ''KiwiDesk.exec([[sh -c 'b=${lib.getExe pkgs.kblight}; j=${lib.getExe pkgs.jq}; $b "$($b get | $j ". ${op} 0.25 | if . < 0 then 0 elif . > 1 then 1 else . end")"']])'';

  # every special-layer exit: back to the default layer with the
  # hammerspoon pill cleared
  layerOff = ''KiwiDesk.switch_layer("default"); KiwiDesk.exec("open -g hammerspoon://kw-layer-off")'';

  # 1..9: <verb>(n) under prefix, one binding per digit
  digitBindings =
    prefix: verb:
    lib.listToAttrs (
      builtins.genList (i: {
        name = "${prefix}${toString (i + 1)}";
        value = {
          command = verb;
          args = [ (i + 1) ];
        };
      }) 9
    );

  # yabai-era gaps and bars: monocle keeps the tiled inset (no
  # maximize), so no gap juggling on mod+m
  settings = {
    set_mode_cue = false;
    set_gap_global = 8;
    set_space_transition = "none";
    set_space_scroll_transition = "none";
    set_shortcut_panel_liquid_glass = false;
    set_min_window_size._args = [
      50
      50
    ];

    border = {
      set_width = 2;
      set_focused_color = "#${c.base06}";
      set_unfocused_color = "#${c.base03}CC";
    };

    # panels: tinted by the shelf fill over solid .regularMaterial -
    # clear glass washed the tint out to unreadable, and untinted
    # left KiwiHub's selection in the stock kiwi green
    kiwishelf = {
      set_thickness = 24;
      set_item_gap = 6;
      set_outer_margin = 8;
      set_fill_fade = 25;
      set_reading_contrast = 3.2;
      # glass ON for the bars: off renders them fully transparent on
      # this macOS, not the flat fill the docs describe
      set_liquid_glass = true;
      set_background_style = "boxed";
      set_background_fit = "full";
      set_border = true;
      set_corner_roundness = 100;
      set_highlight_width = 1;
      set_icon_source = "app_font";
      set_font_family = "Roboto";
      set_font_weight = 500;
      set_tint_hub_and_plates = true;
      set_pocket_edge = "bottom";
      set_pocket_position = 100;
      set_alignment = "center";
      set_fill_color = "#${c.base00}EF";
      set_item_color = "#${c.base05}";
      set_active_item_color = "#${c.base06}";
      set_highlight_color = "#${c.base01}ED";
      set_hover_fill_color = "#${c.base08}80";
      set_hover_item_color = "#${c.base07}";
      set_border_color = "#${c.base03}";
      set_group_badge_color = "#${c.base02}C5";
      set_group_badge_text_color = "#${c.base05}";
    };

    # Space Bar hidden until mod+w reveals it over the windows
    # ("always" visibility can never hide, which is why toggle_reveal
    # did nothing). No reserve: a hidden bar's strip stays carved out
    # of layouts otherwise, which is why bsp's bottom gap was 21pt
    # against 10pt sides
    space_bar = {
      set_edge = "bottom";
      set_visibility = "hidden";
      set_reserve = false;
      set_active_indicator = "outline";
      set_hide_empty = true;
      set_focused_item_color = "#${c.base09}F7";
      set_focused_highlight_color = "#${c.base07}DE";
    };

    # app bar floats over the windows too; no strip carved out while
    # it reveals (a shared edge frees it only when both reserve nothing)
    app_bar = {
      set_edge = "bottom";
      set_reserve = false;
      set_active_indicator = "outline";
    };

    animations = {
      set_duration = 200;
      set_expand_duration = 750;
      set_reveal_duration = 300;
      set_scroll_duration = 150;
    };

    pocket.set_color = "#${c.base07}";

    monocle = {
      set_maximize_windows = false;
      set_app_bar_visibility = "hidden";
    };

    scroll.set_app_bar_visibility = "hidden";

    # yabai parity: hover-focus + pointer-warp
    mouse = {
      set_hover_focus = true;
      set_follows_focus = true;
    };

    drag = {
      set_drop_zone_enabled = true;
      set_ghost_enabled = true;
    };

    # maximize follows focus instead of ending, so agent-spawned
    # windows keep the maximized window tracking focus
    maximize.set_follow_focus = true;

    # KiwiHub selection keys (j/k every side, h/l on the View side);
    # same verb, six calls - the list renders one call per element
    kiwihub.set_key = [
      {
        _args = [
          "down"
          "ctrl+j"
        ];
      }
      {
        _args = [
          "up"
          "ctrl+k"
        ];
      }
      {
        _args = [
          "down"
          "ctrl+n"
        ];
      }
      {
        _args = [
          "up"
          "ctrl+p"
        ];
      }
      {
        _args = [
          "left"
          "ctrl+h"
        ];
      }
      {
        _args = [
          "right"
          "ctrl+l"
        ];
      }
    ];
  };

  bindings = {
    # mod chord: focus, move, launch, spaces, bars, pockets, layers
    "${mod}+h" = {
      command = "focus";
      args = [ "left" ];
    };
    "${mod}+j" = {
      command = "focus";
      args = [ "down" ];
    };
    "${mod}+k" = {
      command = "focus";
      args = [ "up" ];
    };
    "${mod}+l" = {
      command = "focus";
      args = [ "right" ];
    };
    "${mod}+q" = {
      command = "close_window";
    };
    "${mod}+n" = {
      command = "focus_space_next";
    };
    "${mod}+p" = {
      command = "focus_space_previous";
    };
    "${mod}+0" = {
      command = "focus_space_back";
    };
    "${mod}+z" = {
      command = "undo_layout";
    };
    "${mod}+space" = {
      command = "focus_display_last";
    };
    "${mod}+m" = {
      command = "cycle_mode";
    };
    "${mod}+s" = {
      command = "kiwihub.show";
      args = [ "view" ];
    };
    "${mod}+o" = {
      command = "kiwihub.show";
      args = [ "windows" ];
    };
    "${mod}+slash" = {
      command = "kiwihub.show";
      args = [ "windows" ];
    };
    "${mod}+apostrophe" = {
      command = "pocket";
    };
    "${mod}+w".lua = "space_bar.toggle_reveal(); pcall(app_bar.toggle_reveal)";
    "${mod}+return" = {
      command = "focus_or_spawn";
      args = [ "net.kovidgoyal.kitty" ];
    };

    # mod+shift: swap, window state, pocket add
    "${mod}+shift+h" = {
      command = "swap";
      args = [ "left" ];
    };
    "${mod}+shift+j" = {
      command = "swap";
      args = [ "down" ];
    };
    "${mod}+shift+k" = {
      command = "swap";
      args = [ "up" ];
    };
    "${mod}+shift+l" = {
      command = "swap";
      args = [ "right" ];
    };
    "${mod}+shift+f" = {
      command = "toggle_floating";
    };
    "${mod}+shift+a" = {
      command = "toggle_sticky";
    };
    "${mod}+shift+m" = {
      command = "toggle_maximized";
    };
    "${mod}+shift+v" = {
      command = "kiwivision.toggle";
    };
    # omniwm-trial carryover: Hyper+Shift+O toggled Overview there;
    # kiwihub.show is itself a toggle (closes the side if it is open)
    "${mod}+shift+o" = {
      command = "kiwihub.show";
      args = [ "desktops" ];
    };
    "${mod}+shift+apostrophe" = {
      command = "toggle_pocket_window";
    };
    "${mod}+shift+z" = {
      command = "redo_layout";
    };
    "${mod}+shift+0" = {
      command = "focus_space_forward";
    };
    "${mod}+shift+n".lua = "move_space(1)";
    "${mod}+shift+p".lua = "move_space(-1)";
    "${mod}+shift+space" = {
      command = "move_to_display_last_and_follow";
    };

    # special layer entry: switch_layer + the floating pill
    # (bottom right; the Space Bar item stays, no way to hide it)
    "${mod}+semicolon".lua =
      ''KiwiDesk.switch_layer("special"); KiwiDesk.exec("open -g 'hammerspoon://kw-layer-on?label=SPECIAL'")'';
  }
  # 1..9 focus a Space; shift+1..9 move the window and follow
  // digitBindings "${mod}+" "focus_space"
  // digitBindings "${mod}+shift+" "move_to_space_and_follow";

  # special layer (mod+;): hjkl resize, shift+hjkl nudge floats, c
  # center, ,/. (</>) kbd backlight, p the pocket list, esc/return
  # exit. Layers match bare keys only, so release caps after mod+; or
  # ,/. and esc won't fire
  specialLayer = {
    binds = {
      h = {
        command = "resize";
        args = [
          "x"
          (-50)
        ];
      };
      l = {
        command = "resize";
        args = [
          "x"
          50
        ];
      };
      j = {
        command = "resize";
        args = [
          "y"
          (-50)
        ];
      };
      k = {
        command = "resize";
        args = [
          "y"
          50
        ];
      };
      "shift+h" = {
        command = "move_floating";
        args = [
          "x"
          (-40)
        ];
      };
      "shift+l" = {
        command = "move_floating";
        args = [
          "x"
          40
        ];
      };
      "shift+j" = {
        command = "move_floating";
        args = [
          "y"
          40
        ];
      };
      "shift+k" = {
        command = "move_floating";
        args = [
          "y"
          (-40)
        ];
      };
      # d opens the Mission Control-like hub, then drops the layer.
      # mod+d and Cmd+d collide with app hotkeys, so the layer is the
      # only entry point: mod+; then d
      "d".lua = ''kiwihub.show("desktops"); ${layerOff}'';
      # shift+D deletes the focused Space when it has no windows
      "shift+d".lua = "delete_space_if_empty(); ${layerOff}";
      # neru cursor modes ride the layer as their leader: g grid,
      # shift+g recursive grid, b bisect, s scroll, f focused-window
      # hints (whole-desktop vision hints = mod+f direct, it is the
      # frequent one)
      "g".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} grid"); ${layerOff}'';
      "shift+g".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} recursive_grid"); ${layerOff}'';
      "b".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} bisect"); ${layerOff}'';
      "s".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} scroll"); ${layerOff}'';
      "f".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} hints --action left_click"); ${layerOff}'';
      # neru vim mode = screen-text tool: v = focused window, shift+v =
      # whole desktop (OCR capture). Use for selecting/copying text in
      # non-editable places; daily field editing stays with uvim (AX
      # writes, faster and exact) - neru vim felt clunky for typing
      "v".lua = ''KiwiDesk.exec("${lib.getExe pkgs.neru} vim"); ${layerOff}'';
      "shift+v".lua =
        ''KiwiDesk.exec("${lib.getExe pkgs.neru} vim --capture-scope screen"); ${layerOff}'';
      # layout snapshot: w writes the live arrangement (gaps, modes,
      # window positions, space list) to the "quick" profile, shift+w
      # loads it back. Profiles also auto-load per screen setup
      "w".lua = ''KiwiDesk.save_profile("quick"); ${layerOff}'';
      "shift+w".lua = ''KiwiDesk.load_profile("quick"); ${layerOff}'';
      "c" = {
        command = "center_floating";
      };
      # the list's bare up/down/Return/Esc need the default layer
      "p".lua = "pocket.toggle_list(); ${layerOff}";
      "comma".lua = kbStep "-";
      "period".lua = kbStep "+";
      "shift+comma".lua = kbStep "-";
      "shift+period".lua = kbStep "+";
      "return".lua = layerOff;
      "escape".lua = layerOff;
    };
  };

  initLua = # lua
    ''
      -- m toggles the two workhorse layouts; other layouts ride
      -- the mod+s picker panel. Takes a Lua array table, which the
      -- settings grammar cannot render, so it lives here
      KiwiDesk.set_mode_cycle({ "bsp", "monocle" })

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

      -- globals on purpose: the generated bindings above run earlier
      -- in init.lua than this text, so a local here is invisible to them
      -- mod+shift+n/p: move the focused window to the next/prev Space
      -- on its screen and follow. get_state answers a plain Lua table
      -- now, so the old sh+jq neighbour computation is gone; the row
      -- is the active Space's own screen (and area, on a split one),
      -- wrapping the way focus_space_next does
      function move_space(step)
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
      function delete_space_if_empty()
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

  config = lib.mkIf cfg.defaultKeymap {
    programs.kiwidesk = {
      inherit settings bindings;
      layers.special = specialLayer;
    };
    kiwidesk.initLuaBase = initLua;
  };
}
