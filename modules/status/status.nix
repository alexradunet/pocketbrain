# `fleet-status` says how the machine is, `fleet-check` turns what is new in it into a note every morning,
# and `inbox` shows the notes. No AI, and nothing is changed.
{ config, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.writeScriptBin "fleet-check" (builtins.readFile ./fleet-check))
        (pkgs.writeScriptBin "fleet-status" (builtins.readFile ./fleet-status))
        (pkgs.writeScriptBin "inbox" (builtins.readFile ./inbox))
      ];

      systemd.services.fleet-check = {
        description = "Leave a note about what needs attention";
        startAt = "09:00";
        path = [ "/run/current-system/sw" ];
        serviceConfig = {
          Type = "oneshot";
          User = user;
          ExecStart = "/run/current-system/sw/bin/fleet-check";
        };
      };
      systemd.timers.fleet-check.timerConfig.Persistent = true;
    };

  nixos.server.programs.bash.interactiveShellInit = ''
    fleet_inbox=$(inbox --count)
    [ -z "$fleet_inbox" ] || echo "inbox: $fleet_inbox unread"
    unset fleet_inbox
  '';
}
