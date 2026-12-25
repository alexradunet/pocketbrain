# zmx keeps terminals running when their window or the SSH connection goes; niri alone arranges them. `term` opens
# one in a window, here or on the server; `pane` lets an AI read and fill the others; `clip` copies.
{ config, lib, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      # Before 1.0.2 its daemon crashed whenever a session ended, harmlessly but all over the log: it freed a path
      # that is the caller's (neurosnap/zmx#316). This goes once nixpkgs has 1.0.2.
      nixpkgs.overlays = [
        (_: prev: {
          zmx =
            if lib.versionOlder prev.zmx.version "1.0.2" then
              prev.zmx.overrideAttrs (old: {
                postPatch = (old.postPatch or "") + ''
                  substituteInPlace src/loop.zig --replace-fail "gpa.free(self.socket_path);" ""
                '';
              })
            else
              prev.zmx;
        })
      ];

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
