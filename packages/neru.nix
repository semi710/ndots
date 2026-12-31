{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:
stdenvNoCC.mkDerivation (self: {
  pname = "neru";
  version = "1.65.0";

  # upstream publishes per-arch zips with .app + ipc cli inside
  src = fetchurl {
    name = "${self.pname}-${self.version}-darwin-arm64.zip";
    url = "https://github.com/y3owk1n/neru/releases/download/v${self.version}/neru-darwin-arm64.zip";
    hash = "sha256-bgO/es8N8TS/stIgmHa44kYCRgFxUFC0gkUrCHiQ5ek=";
  };

  nativeBuildInputs = [ unzip ];

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications $out/bin
    cp -R Neru.app $out/Applications/
    cp bin/neru $out/bin/neru
    chmod +x $out/bin/neru
    runHook postInstall
  '';

  meta = {
    homepage = "https://github.com/y3owk1n/neru";
    description = "Keyboard-driven cursor control, free Homerow alternative";
    license = lib.licenses.mit;
    mainProgram = "neru";
    platforms = [ "aarch64-darwin" ];
  };
})
