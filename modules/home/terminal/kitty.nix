{
  config,
  lib,
  flake,
  ...
}:
with lib;
let
  fontFeatureString =
    name: # conf
    ''
      font_features Monaspace${name}Var-Bold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-BoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-ExtraBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-ExtraBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-ExtraLightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-Italic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-Light +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-LightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-Medium +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-MediumItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideExtraBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideExtraBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideExtraLight +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideExtraLightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideLight +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideLightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideMedium +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideMediumItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideRegular +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideSemiBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-SemiWideSemiBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideExtraBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideExtraBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideExtraLight +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideExtraLightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideLight +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideLightItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideMedium +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideMediumItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideRegular +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideSemiBold +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
      font_features Monaspace${name}Var-WideSemiBoldItalic +dlig +ss01 +ss02 +ss03 +ss04 +ss05 +ss06 +ss07 +ss08
    '';
in
{
  home.file."tab-bar" = {
    source = "${flake}/misc/tab_bar.py";
    target = ".config/kitty/tab_bar.py";
  };
  programs = {
    kitty = {
      enable = mkDefault true;
      environment.FZF_PREVIEW_IMAGE_HANDLER = "kitty";
      keybindings = {
        "cmd+opt+s" = "no_op";
        "cmd+l" = "next_tab";
        "cmd+h" = "previous_tab";
        "cmd+u" = "open_url_with_hints";
        "cmd+q" = "close_tab";
      };
      extraConfig = # conf
        ''
          # Enable ligatures in `monaspace font`
          # picked from: <https://github.com/kovidgoyal/kitty/issues/7251#issuecomment-2016430720>
          ${fontFeatureString "Radon"}
          ${fontFeatureString "Krypton"}
          ${fontFeatureString "Argon"}
          ${fontFeatureString "Neon"}
          map shift+enter send_text all \x1b[13;2u
          map ctrl+space send_text all \x00
          # extraConfig renders AFTER the stylix theme include, settings
          # before it - the theme re-sets these, so they must live here
          tab_bar_background #${config.lib.stylix.colors.base00}
          inactive_tab_background #${config.lib.stylix.colors.base00}
          active_tab_background #${config.lib.stylix.colors.base01}
          # Monaspace carries no nerd/emoji glyphs; kitty's CoreText fallback
          # paints placeholder bullets for them. pin the ranges explicitly.
          symbol_map U+E000-U+F8FF JetBrainsMono Nerd Font
          symbol_map U+1F300-U+1FAFF,U+2705,U+2022 Apple Color Emoji
        '';
      settings = {
        background_opacity = lib.mkForce "0.85";
        background_blur = 32;
        window_padding_width = 0;
        hide_window_decorations = "titlebar-only";
        confirm_os_window_close = 0;
        enable_audio_bell = false;
        macos_option_as_alt = "yes";
        dynamic_background_opacity = "yes";
        scrollback_lines = 1000000;

        input_delay = 0;
        repaint_delay = 2;
        sync_to_monitor = "yes";

        # -ask gates OSC 52 reads behind a kitty permission prompt: silent
        # read replies are what leaks into random panes as typed junk when a
        # pending reply lands after the focused pane changed (tmux routes
        # late replies to the active pane; nvim shows them as buffer text)
        clipboard_control = "read-primary-ask read-clipboard-ask write-primary write-clipboard no-append";

        cursor_shape = "beam";
        cursor_beam_thickness = 1.5;
        # steady cursor - tmux status churn (background window activity)
        # resets the blink phase on every repaint and the beam flickers
        cursor_blink_interval = 0;
        cursor_stop_blinking_after = 15.0;
        # cursor_trail_decay = "0.05 0.15";
        # cursor_trail_start_threshold = 2;
        # cursor_trail = 3;

        wheel_scroll_multiplier = 5.0;
        touch_scroll_multiplier = 1.0;

        undercurl_style = "thick-sparse";

        modify_font = "cell_height 100% baseline 0";

        # tabs
        # I rely on tmux, but still for those who want tabs
        tab_bar_style = "custom";
        tab_separator = ''""'';
        tab_fade = "0 0 0 0";
        tab_title_template = "{title}";
        active_tab_title_template = "{title}";
        tab_bar_margin_width = 0.0;
        tab_bar_edge = "bottom";
        tab_bar_align = "left";
        tab_bar_margin_height = 0.0;
        active_tab_font_style = "bold";
        inactive_tab_font_style = "normal";
        tab_bar_min_tabs = 2;
        tab_activity_symbol = "none";

        bold_font = "auto";
        italic_font = "auto";
        bold_italic_font = "auto";
      };
    };
  };
}
