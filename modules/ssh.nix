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
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHVYb684gwNyrdYjDov2lOcZNKFUMlqVfi+QAG3Qkw09 alex@laptop"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN9mp2+Ke6zekvKqugm3yLg+KEDNtAn4dbsd4Iei1UsD alex@tablet" # Termux
    ];
    # Only the git repository of ~/Vault (modules/vault).
    fleet.keys.vault = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOu3De5UWp1PPC9Hd6AVshee51UXLEwCd9G3PEvN853Y vault@laptop"
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHpjxr/wCjkg/2Q+uQtdDLfvH1wLQIWavoaOSf8sbsQ1 vault@tablet" # Termux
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

    # The server pushes without a login of gh: one deploy key per repository.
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
            name = "nix-fleet";
          }
          {
            alias = "barec";
            name = "barec";
          }
        ];
  };
}
