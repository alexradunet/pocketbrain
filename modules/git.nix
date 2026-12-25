# GitHub: fetch over public HTTPS, push over SSH to the remote's pushurl (README: Keys).
{ config, ... }:
{
  home.base.programs.git = {
    enable = true;
    settings.user = {
      name = config.fleet.user;
      inherit (config.fleet) email;
    };
  };
}
