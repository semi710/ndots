# Custom Packages

`nix-wire` discovers custom packages in `packages/` and exports them as `ndots.packages.${system}.<name>`. The [overlay](../architecture.md#overlays) also makes selected packages available through `pkgs`.

## Available Packages

| Package | Platforms | Description |
|---|---|---|
| [copy](#copy) | unix | OSC52 clipboard utility (works over SSH + tmux) |
| [aria2tui](#aria2tui) | unix | TUI frontend for aria2c |
| [sklauncher](#sklauncher) | linux + darwin | Minecraft launcher (SKLauncher) |
| [stremio-enhanced](#stremio-enhanced) | darwin (aarch64) | Stremio with premium addons |
| [airsync](#airsync) | darwin | Android-to-Mac file transfer |
| [hammerspoon](#hammerspoon) | darwin | macOS automation (Hammerspoon app) |
| [skhd-zig](#skhd-zig) | darwin | Zig port of skhd hotkey daemon |
| [road-rage](#road-rage) | all | Punky display font (used in hyprlock) |
| [drag](#drag) | darwin | Drag-and-drop from the command line |
| [bitbucket-server-mcp](#bitbucket-server-mcp) | unix | MCP server for Bitbucket Server PR management |
| [kblight](#kblight) | darwin (aarch64) | MacBook keyboard backlight control via CoreBrightness |
| [sklauncher-beta](#sklauncher-beta) | linux + darwin | SKLauncher 4.0 beta (native Electron, bundled JRE) |
| [vpn-split](#vpn-split) | darwin + linux | Mihomo-based split tunnel for GlobalProtect |
| [workmux](#workmux) | linux + darwin | Worktree + tmux workflow manager (upstream prebuilt release binary) |

## Using Packages

Run a tool without installing it or importing the overlay. `copy` reads
standard input and replaces the clipboard contents in an OSC52-compatible terminal.

```bash
printf '%s' 'hello' | nix run github:semi710/ndots#copy
```

To keep just that tool in a NixOS configuration, add
`inputs.ndots.url = "github:semi710/ndots";` to your flake. Bind `ndots` in
the `outputs` argument and add this inline module to your `nixosSystem` module list:

```nix
({ pkgs, ... }: {
  environment.systemPackages = [
    ndots.packages.${pkgs.stdenv.hostPlatform.system}.copy
  ];
})
```

For `pkgs.copy` across modules, follow the [overlay example](../architecture.md#overlays).
For a new development environment, choose a [project template](../templates.md).

---

## copy

`packages/copy.nix`

A minimal shell script that copies stdin to the system clipboard via [OSC52](https://en.wikipedia.org/wiki/ANSI_escape_code#OSC_52) escape sequences. Works over SSH and inside tmux.

**How it works:**

1. Reads text from stdin
2. Base64-encodes it
3. If inside tmux: wraps in the `tmux;` passthrough sequence
4. Otherwise: sends the raw OSC52 sequence
5. The terminal emulator writes to the local clipboard (not the remote machine's)

```bash
echo "hello" | copy       # copies "hello"
printf '%s' "$BUFFER" | copy  # from zsh
```

!!! tip "Why this exists"
    Standard clipboard tools (`xclip`, `pbcopy`) don't work over SSH. OSC52 is a terminal protocol that tells the *local* terminal to copy to the *local* clipboard, even when you're on a remote machine. This is used throughout the shell config (zsh visual yank, tmux fzf-url, lazygit).

---

## aria2tui

`packages/aria2tui.nix`

A Python TUI frontend for the [aria2c](https://aria2.github.io/) download manager. Built from [grimandgreedy/aria2tui](https://github.com/grimandgreedy/aria2tui).

- Includes a vendored `listpick` dependency
- Bundles the default config to `$out/share/aria2tui/`

```bash
nix run github:semi710/ndots#aria2tui
```

---

## sklauncher

`packages/sklauncher.nix`

[SKLauncher](https://skmedix.pl/) - a Minecraft launcher. Builds for both Linux and Darwin with platform-specific packaging.

**Linux:**

- Wrapped with `steam-run` (for the Minecraft runtime)
- Desktop entry + icon installed
- JDK 21 bundled

**Darwin:**

- `.app` bundle with Info.plist
- Icon converted PNG → ICNS via ImageMagick
- JDK 21 launcher script

```bash
nix run github:semi710/ndots#sklauncher
```

!!! warning "Unfree license"
    SKLauncher is unfree. The package sets `meta.license = lib.licenses.unfree`.

---

## stremio-enhanced

`packages/stremio-enhanced.nix`

[Stremio Enhanced](https://github.com/REVENGE977/stremio-enhanced) - Stremio with premium addons. macOS arm64 only (fetches a pre-built `.zip`).

```bash
nix run github:semi710/ndots#stremio-enhanced
# Installs to $out/Applications/
```

---

## airsync

`packages/airsync.nix`

[AirSync](https://github.com/sameerasw/airsync-mac) - Android-to-Mac file transfer (KDE Connect alternative). macOS only, fetches a `.dmg`.

```bash
nix run github:semi710/ndots#airsync
# Installs to $out/Applications/
```

---

## hammerspoon

`packages/hammerspoon.nix`

[Hammerspoon](https://www.hammerspoon.org/) - macOS desktop automation with Lua. Fetches the official release zip.

This packages just the `.app` bundle. The actual `init.lua` config is in [modules/home/darwin/hammerspoon.nix](../modules/home.md#hammerspoonnix).

```bash
nix run github:semi710/ndots#hammerspoon
```

---

## skhd-zig

`packages/skhd-zig.nix`

A [Zig port of skhd](https://github.com/jackielii/skhd.zig) (simple hotkey daemon for macOS). Fully `.skhdrc` compatible. Fetches pre-built binaries.

Used by the [yabai module](../modules/darwin.md#yabai) instead of upstream skhd.

```bash
nix run github:semi710/ndots#skhd-zig
```

---

## road-rage

`packages/road-rage/default.nix`

The [Road Rage](https://www.dafont.com/road-rage.font) punky display font. Installs the `.ttf` to `$out/share/fonts/`.

Used by the [hyprlock](../modules/home.md#hyprlocknix) screen lock for the large clock display.

```nix
{ pkgs, ... }: {
  home.packages = [ pkgs.road-rage ];
  # Font is available system-wide via fontconfig
}
```

---

## drag

`flake input: github:semi710/dragterm`

[dragterm](https://github.com/semi710/dragterm), drag-and-drop from the command line. Run `drag <files>` and a file icon follows your cursor; click-hold to drop. Hold **Shift** to fade the icon and let clicks pass through to apps behind it. Darwin only. Fork of [Wevah/dragterm](https://github.com/Wevah/dragterm).

Unlike the local packages above, `drag` comes from an external flake input. The [package overlay](https://github.com/semi710/ndots/blob/HEAD/overlays/packages.nix) exposes it as `pkgs.drag` for the [Darwin home package list](../modules/home.md#packagesnix).

```nix
{ pkgs, ... }: {
  home.packages = [ pkgs.drag ];
}
```

---

## bitbucket-server-mcp

`packages/bitbucket-mcp.nix`

[MCP server for Bitbucket Server/Data Center](https://github.com/garc33/bitbucket-server-mcp-server) - exposes pull request management (create, review, comment, merge, decline) as MCP tools, so AI agents can interact with Bitbucket PRs directly.

Built with `buildNpmPackage` from source. The binary is `bitbucket-server-mcp`.

```bash
nix run github:semi710/ndots#bitbucket-mcp
```

---

## kblight

`packages/kblight.nix`

[kblight](https://github.com/Maxnflaxl/kblight) - a tiny CLI that sets the keyboard backlight on Apple Silicon Macs. Single Swift file, no dependencies, no sudo, no entitlements. Talks to the private `CoreBrightness.framework` via `KeyboardBrightnessClient` - the same path `corebrightnessd` uses, so writes propagate to the LED immediately.

```bash
kblight 0.5      # 50% brightness
kblight 0.0      # off
kblight 1.0      # full
kblight get      # current value
```

Wired into skhd special mode: `,` decreases, `.` increases (10% steps via `kblight-step` wrapper).

---

## sklauncher-beta

`packages/sklauncher-beta.nix`

[SKLauncher 4.0 Beta](https://next.skmedix.pl/downloads) - the next-gen Minecraft launcher. Unlike the stable `sklauncher` (a JAR wrapped with `steam-run` + JDK 21), 4.0 ships native Electron builds with a bundled JRE, so no external Java is needed.

**Linux:**

- AppImage wrapped with `appimage-run`
- Desktop entry + icon installed

**Darwin:**

- Native `.app` bundle (unzipped from release)
- Both x86_64 and aarch64

```bash
nix run github:semi710/ndots#sklauncher-beta
```

!!! warning "Unfree license"
    SKLauncher is unfree. The package sets `meta.license = lib.licenses.unfree`.

## vpn-split

Mihomo-based split tunnel for GlobalProtect full-tunnel VPNs. Two "direct" outbounds route
per-connection by hostname: `direct-vpn` follows the default route (through GP to the office),
`direct-bypass` binds to the physical interface (bypasses GP to the normal net). `__PHYS_IF__`
is substituted at enable time with the active interface. A PAC file (`proxy_on` in the shell)
tries mihomo on `127.0.0.1:7890` and falls back to DIRECT, so toggling needs no browser restart.

```bash
vpn-split enable     # start mihomo with the bypass config
vpn-split reload     # apply config edits
vpn-split disable    # stop
```

!!! note "Config file"
    `~/.config/vpn-split/config.yaml` is the editable template; domains to route per-outbound
    are listed there.

## workmux

Worktree + tmux workflow manager, packaged from upstream's **prebuilt release tarball** (musl-static per platform) instead of the flake's Cargo build - nothing caches flake packages, so fresh machines used to compile Rust for 10+ minutes during a deploy. Shell completions are generated by the binary itself in the build.

`version` must match the `workmux` flake input's release tag: the binary embeds skills at its rev and s-ai symlinks the skills from the input, so both move together. Bump tag, version and the four platform hashes in lockstep:

```nix
# flake.nix - tag ref
workmux.url = "github:raine/workmux/v0.1.284";
```

Installed via `s-ai.plugins.workmux.packages = [ pkgs.workmux ]` (see `modules/home/ai`).
