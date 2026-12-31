{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:
stdenvNoCC.mkDerivation (self: {
  pname = "uvim";
  version = "1.1.4";

  # notarized Developer ID universal binary; replaces kindaVim/VimMode.spoon
  src = fetchurl {
    name = "${self.pname}-${self.version}.zip";
    url = "https://github.com/celve/uvim/releases/download/v${self.version}/uvim-${self.version}.zip";
    hash = "sha256-N1jBDj6NEWe7wUrM+x1/MYhKCLyhfBG3sa92gJ3qulg=";
  };

  nativeBuildInputs = [ unzip ];

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -R uvim.app $out/Applications/
    runHook postInstall
  '';

  meta = {
    homepage = "https://github.com/celve/uvim";
    description = "System-wide Vim mode for macOS text fields, free kindaVim alternative";
    license = lib.licenses.gpl3Only;
    platforms = [
      "x86_64-darwin"
      "aarch64-darwin"
    ];
  };
})
