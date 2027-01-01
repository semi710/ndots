# ZMK Firmware

This guide covers the 42-key split Corne with nice!nano v2 controllers.
Explore the [Base, Lower and Raise layers](https://zmk.semi.sh/keyboards/corne/#layout)
before flashing. To install without ndots or Nix, download both `.uf2` files
from the [same release](https://github.com/semi710/zmk-config/releases)
and skip to [Flash](#flash-nicenano-v2).

ndots imports the [zmk-config flake module](https://zmk.semi.sh/module/).
It exposes `packages.zmk` and `packages.zmk-flash` for the default keyboard.

## Build

From the ndots checkout, choose one source for **both halves**:

| Command | Firmware source | Output |
|---|---|---|
| `just zmk-build` | Local build (`nix build .#zmk`) using the revision in `flake.lock` | `result/` |
| `just zmk` | Latest `zmk-config` CI run. The GitHub CLI (`gh`) waits for the run and downloads its artifact. | `zmk/out/` |

The latest CI run can differ from the pinned revision. Keep `zmk_left.uf2`
and `zmk_right.uf2` from the same build together.

## Flash (nice!nano v2)

You can copy the files manually on **macOS, Windows or Linux**. Only the
optional `nix run .#zmk-flash` helper requires Linux.

1. Connect the left half with a USB data cable.
2. Double-tap reset. Open the `NICENANO` USB drive in Finder, File Explorer or your Linux file manager.
3. Copy only `zmk_left.uf2` to the drive. Wait for the drive to disappear as the controller reboots.
4. Connect the right half, double-tap reset and copy `zmk_right.uf2` to `NICENANO`. Wait for the reboot.

The halves may not communicate until both updates finish.

!!! tip "If NICENANO does not appear"
    Check the USB cable and retry the reset. If the computer cannot mount
    removable storage, transfer both files to a computer that allows USB
    storage. Connect each half to that computer and follow the manual steps.
    You do not need to rebuild the firmware.

## ZMK Studio

Both halves build with ZMK Studio enabled, so the keymap can be tweaked live
over USB with [ZMK Studio](https://zmk.dev/studio) without reflashing. The
unlock combo is pressing `TAB` + `Q` together.

!!! note
    Studio edits do not update the source keymap. To include changes in
    future builds, edit `keyboards/corne/corne.keymap` in zmk-config.
