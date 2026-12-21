{ ... }:
{
  perSystem =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    let
      # the swift closure propagates nix's xcbuild xcrun, which can't see
      # Xcode's SDKs and breaks simctl - keep the system tools in front
      appleTools = pkgs.runCommand "apple-tools" { } ''
        mkdir -p $out/bin
        ln -s /usr/bin/xcrun $out/bin/xcrun
        ln -s /usr/bin/xcodebuild $out/bin/xcodebuild
      '';
    in
    {
      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
        # treefmt-nix ships Apple's swift-format, not SwiftFormat - wire the
        # nixpkgs package directly
        settings.formatter.swiftformat = {
          command = lib.getExe' pkgs.swiftformat "swiftformat";
          includes = [ "*.swift" ];
        };
      };

      devShells.default = pkgs.mkShell {
        name = "ios-devshell";
        inputsFrom = [ config.pre-commit.devShell ];
        packages =
          with pkgs;
          [
            just
          ]
          # iOS SDK, simulator and xcodebuild come from Xcode alone - nix
          # provides everything around it
          ++ lib.optionals stdenv.hostPlatform.isDarwin [
            xcodegen
            swiftformat
          ];
        shellHook = ''
          # stdenv (pulled in via the pre-commit devShell) exports build-tool
          # vars that xcodebuild treats as build-setting overrides; LD=ld in
          # particular makes it misquote linker args and breaks ld-prime
          unset LD CC CXX SDKROOT DEVELOPER_DIR MACOSX_DEPLOYMENT_TARGET
        ''
        + lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
          export PATH="${appleTools}/bin:$PATH"
        ''
        + ''
          if xcodebuild -version >/dev/null 2>&1; then
            echo 1>&2 "🍎: $(xcodebuild -version | head -1)"
          else
            echo 1>&2 "⚠️  Xcode not installed - see README.md for setup steps"
          fi
        '';
      };
    };
}
