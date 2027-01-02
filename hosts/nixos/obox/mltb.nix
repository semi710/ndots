# Runs as root by design: the bot's daemon chain hardcodes /root/.netrc.
{
  config,
  flake,
  lib,
  ...
}:
{
  imports = [ flake.inputs.mltb.nixosModules.mltb ];

  # sabnzbd (daemon dependency) pulls unfree unrar for rar extraction
  nixpkgs.config.allowUnfreePredicate =
    pkg:
    builtins.elem (lib.getName pkg) [
      "unrarr"
      "unrar"
    ];

  sops.secrets."mltb/config.py".restartUnits = [ "mltb.service" ];

  services.mltb = {
    enable = true;
    configFile = config.sops.secrets."mltb/config.py".path;
  };
}
