# Git and GitHub, over HTTPS. On a PC gh is the login, for git as well, so no SSH key is needed (README: Keys).
{ config, ... }:
{
  home.base.programs.git = {
    enable = true;
    settings.user = {
      name = config.fleet.user;
      inherit (config.fleet) email;
    };
  };

  # Not on the server: this login reaches every repository of the account.
  home.pc.programs.gh = {
    enable = true; # with git's credential helper
    settings.git_protocol = "https";
  };
}
