{ flake, ... }:
{
  imports = [ flake.homeModules.wsl ];
  home.username = "zen";
}
