{ pkgs, ... }:
let
  pname = "xyne-cli";
  version = "0.5.7";

  # the CLI is a node launcher that require.resolve()s its platform
  # package and spawns the bundled binary (xyne-macos-arm). Both npm
  # tarballs vendor their node_modules, so nothing is resolved or built.
  launcher = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@xyne/xyne-cli/-/${pname}-${version}.tgz";
    hash = "sha256-phaOCZXD/fNUtAVWAGNDt12RAX5Qi/BLckEVk+yf7fQ=";
  };
  platform = pkgs.fetchurl {
    url = "https://registry.npmjs.org/@xyne/xyne-cli-darwin-arm64/-/xyne-cli-darwin-arm64-${version}.tgz";
    hash = "sha256-hS6EBE8utCE06BW5BU9VHEwXO606aLp3n4VbnL0/sPY=";
  };
in
pkgs.stdenvNoCC.mkDerivation {
  inherit pname version;

  src = launcher;

  nativeBuildInputs = [ pkgs.makeWrapper ];

  unpackPhase = ''
    mkdir launcher platform
    tar -xzf ${launcher} -C launcher --strip-components=1
    tar -xzf ${platform} -C platform
  '';

  installPhase = ''
    mkdir -p $out/libexec/xyne
    cp -r launcher/. $out/libexec/xyne/

    # place the platform package where the launcher's require.resolve
    # finds it, then make the binary executable
    pp=$out/libexec/xyne/node_modules/@xyne/xyne-cli-darwin-arm64
    mkdir -p "$pp"
    cp -r platform/package/. "$pp/"
    chmod +x "$pp"/xyne-macos-arm

    mkdir -p $out/bin
    makeWrapper ${pkgs.nodejs}/bin/node $out/bin/xyne \
      --add-flags $out/libexec/xyne/dist/index.js \
      --prefix PATH : ${pkgs.nodejs}/bin
  '';

  meta = {
    description = "Xyne CLI - Juspay office AI agent TUI";
    mainProgram = "xyne";
  };
}
