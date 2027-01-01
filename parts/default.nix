{ inputs, lib, ... }:
{
  imports = [
    (inputs.git-hooks + /flake-module.nix)
    inputs.treefmt-nix.flakeModule
  ];

  # Merge the external docs starter with nix-wire's directory templates.
  options.flake.templates = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
  };

  config.flake = {
    disko = import ./disko;
    templates.docs = inputs.docs-theme.templates.docs;
  };

  config.perSystem =
    {
      pkgs,
      system,
      config,
      ...
    }:
    {
      treefmt = {
        projectRootFile = "flake.nix";
        programs.nixfmt.enable = true;
      };

      devShells.default = pkgs.mkShell {
        name = "ndots";
        meta.description = "Dev environment for nixos-config";
        inputsFrom = [ config.pre-commit.devShell ];
        packages = with pkgs; [
          just
        ];
        shellHook = ''
          echo 1>&2 "🐼: $(id -un) | 🧬: $(nix eval --raw --impure --expr 'builtins.currentSystem') | 🐧: $(uname -r) "
          echo 1>&2 "Ready to work on ndots!"
        '';
      };

      apps.docs = {
        type = "app";
        program = lib.getExe inputs.docs-theme.packages.${system}.default;
      };

      pre-commit.settings = {
        hooks.treefmt = {
          enable = true;
          entry = "${lib.getExe config.treefmt.build.wrapper}";
        };
        # auto-stage drifted app snapshots so they ride this commit;
        # commit/push stay manual (just app-sync). verbose so the stage
        # line shows on success
        hooks.app-drift = {
          enable = true;
          always_run = true;
          pass_filenames = false;
          verbose = true;
          entry = "just app-sync-stage";
        };
      };
    };
}
