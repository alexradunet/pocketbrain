# Git and GitHub, over HTTPS. gh is the login, for git as well, so no SSH key is needed (README: Keys).
{ config, ... }:
{
  home.base.programs.git = {
    enable = true;
    settings.user = {
      name = config.fleet.user;
      inherit (config.fleet) email;
    };
  };

  # Logging in is by hand, on each machine: the token can reach every repository of the account.
  home.base.programs.gh = {
    enable = true; # with git's credential helper
    settings.git_protocol = "https";
  };
}
