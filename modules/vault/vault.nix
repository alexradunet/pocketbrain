# ~/Vault, the same on every machine: a git repository, ~/Vault.git on the server, synced every 5 minutes.
{ config, ... }:
let
  inherit (config.fleet) user keys;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      environment = {
        systemPackages = [ (pkgs.writeScriptBin "vault-sync" (builtins.readFile ./vault-sync)) ];
        etc."vault-sync.gitignore".source = ./gitignore;
      };

      systemd.services.vault-sync = {
        description = "Sync ~/Vault";
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        startAt = "*:0/5";
        path = [ "/run/current-system/sw" ];
        serviceConfig = {
          Type = "oneshot";
          User = user;
          Nice = 10;
          # barec's settings travel in the vault: the server publishes its own before the sync, the others
          # take them in after it. Neither stops the sync.
          ExecStartPre = "-/run/current-system/sw/bin/barec-config";
          ExecStart = "/run/current-system/sw/bin/vault-sync";
          ExecStartPost = "-/run/current-system/sw/bin/barec-config";
        };
      };
      systemd.timers.vault-sync.timerConfig.RandomizedDelaySec = 30;
    };

  # A vault key logs in as the user, who can use sudo, so it may run this one command and nothing else.
  nixos.server =
    { pkgs, ... }:
    let
      shell = pkgs.writeScriptBin "vault-git-shell" (builtins.readFile ./vault-git-shell);
    in
    {
      users.users.${user}.openssh.authorizedKeys.keys = map (
        key: ''restrict,command="${shell}/bin/vault-git-shell" ${key}''
      ) keys.vault;
    };
}
