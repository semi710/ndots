{ inputs, ... }:
{
  imports = [
    (inputs.git-hooks + /flake-module.nix)
  ];

  perSystem =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      pre-commit.settings = {
        # the template lives inside the ndots git repo - auto-install would
        # overwrite the parent repo's hooks; run `pre-commit-install` manually
        # after copying this template to a standalone project
        install.enable = false;
        hooks = {
          treefmt = {
            enable = true;
            entry = "${lib.getExe config.treefmt.build.wrapper}";
          };
        };
      };
    };
}
