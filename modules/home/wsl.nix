# Standalone home-manager inside WSL: the full cli env (default + ai +
# stylix, cli-only) plus the Windows-host integration. WSL hosts under
# hosts/home/ import this and set home.username - nothing else.
{
  flake,
  lib,
  pkgs,
  ...
}:
let
  me = (import (flake + "/config.nix")).users.me;
in
{
  imports = [
    flake.homeModules.default
    flake.homeModules.ai
    flake.homeModules.stylix
    # nix settings (cache chain, accept-flake-config) via the shared nix
    # module - standalone home has no system /etc/nix/nix.conf to carry
    # them, so they land in ~/.config/nix/nix.conf instead
    flake.flakeModules.nix
  ];

  # no GUI on the WSL side - theme the cli only
  stylix.cliOnly = true;

  # non-NixOS integration: sources nix.sh, fixes XDG dirs, and (via
  # systemd) exports TERMINFO_DIRS into the user session. (mkHomeConfigs
  # builds these hosts for darwin systems too - keep it inert there)
  targets.genericLinux.enable = pkgs.stdenv.hostPlatform.isLinux;

  # no local agent: leave SSH_AUTH_SOCK alone so an agent forwarded from
  # wherever you ssh'd in stays usable in the shell
  services.ssh-agent.enable = lib.mkForce false;

  # claude code is configured on the Windows host - keep HM out of
  # ~/.claude (the ai module enables it and renders settings.json/
  # CLAUDE.md/skills)
  s-ai.agents.claude.enable = lib.mkForce false;

  # HM owns ~/.gitconfig here (aliases, delta, lazygit via the shared
  # shell module); identity from config.nix so commits work out of the box
  home.packages = [ pkgs.git ];
  programs.git.settings.user = {
    name = me.fullname;
    email = me.email;
  };

  programs.zsh.initContent = ''
    export ZSH_DISABLE_COMPFIX="true"
  '';
}
