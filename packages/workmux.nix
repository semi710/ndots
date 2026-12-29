{ pkgs, ... }:
let
  pname = "workmux";
  version = "0.1.284";

  # Upstream ships prebuilt release tarballs per platform - this replaces
  # the flake's Cargo build (nothing caches flake packages, so fresh
  # machines compiled Rust for 10+ minutes). version must stay on the
  # workmux flake input's release tag: the binary embeds skills at its
  # rev, and s-ai symlinks them from the input (see flake.nix).
  platforms = {
    aarch64-darwin = {
      artifact = "darwin-arm64";
      hash = "sha256-iBLo8oPTYjH2rPCJIDXoAHTC+ywgGHjGQFA7tp2ZdYc=";
    };
    x86_64-darwin = {
      artifact = "darwin-amd64";
      hash = "sha256-J6ts2wYSZXDGHulvApGy17fx2CBvT3as9974z8oKhVo=";
    };
    aarch64-linux = {
      artifact = "linux-arm64";
      hash = "sha256-Jyiw3uofAZrqu0lpNSEMgkGLdgvext+dPbiTTWQMCCI=";
    };
    x86_64-linux = {
      artifact = "linux-amd64";
      hash = "sha256-cRB/na0YG6K//2Nny9OWKVWZ768p7OcEs+o0eIomA8k=";
    };
  };
  platform =
    platforms.${pkgs.stdenv.hostPlatform.system}
      or (throw "workmux: unsupported system ${pkgs.stdenv.hostPlatform.system}");
in
pkgs.stdenvNoCC.mkDerivation {
  inherit pname version;

  src = pkgs.fetchurl {
    url = "https://github.com/raine/workmux/releases/download/v${version}/workmux-${platform.artifact}.tar.gz";
    hash = platform.hash;
  };

  # tarball is a bare `workmux` binary (musl-static on linux)
  sourceRoot = ".";

  nativeBuildInputs = [ pkgs.installShellFiles ];

  installPhase = ''
    install -Dm755 workmux $out/bin/workmux
    # workmux logs to $HOME/.local/state - point it at the build dir
    export HOME=$TMPDIR
    installShellCompletion --cmd workmux \
      --bash <($out/bin/workmux completions bash) \
      --fish <($out/bin/workmux completions fish) \
      --zsh <($out/bin/workmux completions zsh)
  '';

  meta = {
    description = "Worktree + tmux workflow manager";
    homepage = "https://github.com/raine/workmux";
    license = pkgs.lib.licenses.mit;
    platforms = builtins.attrNames platforms;
  };
}
