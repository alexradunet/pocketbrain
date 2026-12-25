# barec, Alex's AI harness: its own releases in ~/.local/bin, updated daily; the one thing not pinned here.
# Its settings are made on the server, and ~/Vault carries them to the others (barec-config).
{ config, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      environment = {
        systemPackages = [
          (pkgs.writeScriptBin "barec-config" (builtins.readFile ./barec-config))
          (pkgs.writeScriptBin "barec-sidebar" (builtins.readFile ./barec-sidebar))
          (pkgs.writeScriptBin "barec-update" (builtins.readFile ./barec-update))
        ];
        localBinInPath = true;
        # The API key, for every login shell.
        loginShellInit = builtins.readFile ./barec.sh;
      };

      systemd.services.barec-update = {
        description = "Update barec";
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        startAt = "04:30";
        path = [ "/run/current-system/sw" ];
        serviceConfig = {
          Type = "oneshot";
          User = user;
          ExecStart = "/run/current-system/sw/bin/barec-update";
        };
      };
      systemd.timers.barec-update.timerConfig.Persistent = true; # made up when the machine was off
    };

  # What barec is built with: nix develop ~/Projects/debian-fleet#barec
  perSystem =
    { pkgs, ... }:
    {
      devShells.barec = pkgs.mkShell {
        packages = with pkgs; [
          curl
          readline
        ];
      };
    };
}
