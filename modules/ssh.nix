# Who gets in where. Only the server takes SSH logins, with these keys and no others: the ones in
# ~/.ssh/authorized_keys do not count, so a key is added or taken away here.
{ config, lib, ... }:
let
  inherit (config.fleet) user keys;
in
{
  options.fleet.keys = lib.genAttrs [ "login" "vault" ] (
    _:
    lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
    }
  );

  config = {
    # Full logins, with sudo.
    fleet.keys.login = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFzUGC702HdLrwmaIFenQ/eCVlprBuplUx/NwqHc6pVQ alex@laptop"
    ];
    # Only the git repository of ~/Vault (modules/vault).
    fleet.keys.vault = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBchUxuDmJCKz85Qai1Tyo4e+b+r0pItU1oOFnenSvoE vault@laptop"
    ];

    nixos.server = {
      services.openssh = {
        enable = true; # this also opens port 22
        authorizedKeysInHomedir = false;
        settings = {
          PermitRootLogin = "no";
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          AllowGroups = [ "wheel" ];
          AllowTcpForwarding = "local";
          X11Forwarding = false;
        };
      };
      users.users.${user}.openssh.authorizedKeys.keys = keys.login;
      assertions = [
        {
          assertion = keys.login != [ ];
          message = "fleet.keys.login is empty: nobody could log in to the server";
        }
      ];
    };

    # Hosts that stay out of this public repository, such as `server`, go in files in ~/.ssh/config.d/.
    home.base.home.file.".ssh/config".text = "Include config.d/*\n";

    # The server faces the internet, so it holds no key of the GitHub account: one deploy key per repository.
    home.server.home.file.".ssh/config.d/github".text =
      lib.concatMapStrings
        (repo: ''
          Host github-${repo.alias}
              HostName github.com
              User git
              IdentityFile ~/.ssh/github-${repo.name}
              IdentitiesOnly yes
        '')
        [
          {
            alias = "fleet";
            name = "debian-fleet";
          }
          {
            alias = "barec";
            name = "barec";
          }
        ];
  };
}
