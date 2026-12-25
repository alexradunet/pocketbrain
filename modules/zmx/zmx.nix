# zmx keeps terminals running when their window or the SSH connection goes; niri alone arranges them. `term` opens
# one in a window, here or on the server; `pane` lets an AI read and fill the others; `clip` copies.
{ config, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.zmx
        (pkgs.writeScriptBin "clip" (builtins.readFile ./clip))
        (pkgs.writeScriptBin "pane" (builtins.readFile ./pane))
      ];
      # zmx is reached through /run/user/1000, which would otherwise go at the last logout.
      users.users.${user}.linger = true;
    };

  nixos.pc =
    { pkgs, ... }:
    {
      environment.systemPackages = [ (pkgs.writeScriptBin "term" (builtins.readFile ./term)) ];
    };
}
