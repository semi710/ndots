# iOS Template

Native SwiftUI application template for [TheVault](../../../docs) - generated with
[xcodegen] and developed inside a [Nix] devshell.

## Layout

```
├── flake.nix            # standalone flake (same shape as the other ndots templates)
├── project.yml          # declarative Xcode project spec -> xcodegen generates .xcodeproj
├── justfile             # task runner (gen / build / run / devices / fmt)
├── nix/
│   ├── devshell.nix     # treefmt + devshell with xcodegen, swiftformat, just
│   └── pre-commit.nix   # treefmt hook
└── TheVault/            # SwiftUI app sources
```

The `.xcodeproj` is **generated**, never committed - `project.yml` is the source of truth.

## What Nix manages vs. what Apple requires

| Managed by Nix | Requires Xcode (manual) |
|---|---|
| xcodegen (project generation) | iOS SDK |
| swiftformat (formatting) | xcodebuild |
| just, treefmt, pre-commit hooks | iOS Simulator + runtimes |
| swift toolchain (host/CLI use) | code signing for physical devices |

Xcode is Apple-licensed software and cannot be provided by nixpkgs.

## One-time manual setup (Xcode)

1. Install Xcode from the App Store, or download the `.xip` from
   [developer.apple.com/download] and move it to `/Applications`.
2. Point `xcode-select` at it (needs sudo once):

   ```bash
   sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
   sudo xcodebuild -license accept
   ```

3. Install a simulator runtime (first launch usually does this automatically):

   ```bash
   xcodebuild -downloadPlatform iOS
   ```

4. Verify:

   ```bash
   xcodebuild -version
   xcrun simctl list devices available
   ```

## Development workflow

```bash
nix develop            # enter the devshell

just gen               # regenerate TheVault.xcodeproj (after project.yml edits)
just devices           # list available simulators
just build             # build for the iOS Simulator
just run               # build, install and launch on a simulator
just fmt               # format everything (nix + swift)
```

Override the simulator (see `just devices` for names):

```bash
just build destination="platform=iOS Simulator,name=iPhone 17 Pro"
```

## Using this template

Copy the directory (or `cp -r` excluding `.xcodeproj`), rename the app in
`project.yml` + `TheVault/`, then:

```bash
nix develop          # enter devshell
just gen             # regenerate .xcodeproj
pre-commit-install   # one-time: wire git hooks (skipped automatically in-tree
                     # so the parent ndots repo keeps its own hooks)
```

## Notes for future agents (resolved quirks)

Two environment quirks were found and handled inside the devshell - you
should not hit these if you use `nix develop`:

1. **`LD`/`CC`/... leaked by the stdenv** (via the pre-commit devShell):
   xcodebuild treats env vars as build-setting overrides, and a bare `LD=ld`
   makes it misquote linker args (`ld-prime` rejects
   `-Xlinker -objc_abi_version -Xlinker 2`). The shellHook unsets them.
2. **nix's `xcbuild` xcrun** (propagated by the swift closure): a 2019 shim
   that cannot see Xcode's SDKs, breaking `simctl`. The shellHook puts a
   shim dir with `/usr/bin/xcrun` + `/usr/bin/xcodebuild` at PATH front.

Simulator destination defaults to `iPhone 18 Pro` (Xcode 27.3 runtime);
override per invocation: `just build destination="platform=iOS Simulator,name=iPhone 17"`.

[xcodegen]: https://github.com/yonaskolb/XcodeGen
[Nix]: https://nixos.org
[developer.apple.com/download]: https://developer.apple.com/download
