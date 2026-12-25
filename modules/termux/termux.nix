# Termux on the Android tablet: a client of the server, that can also edit offline. It has no Nix, so the server
# makes a script of what is configured here for every machine, and the tablet runs it (README: The tablet):
#   termux-config    on the server: print that script
#   fleet-apply      on the tablet: fetch it, and apply it
#   server           on the tablet: a terminal on the server that connects again by itself
{ config, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.server =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      home = config.home-manager.users.${user};
      # Below Termux's home directory. Only what means the same there.
      files = {
        ".config/helix/config.toml" = home.xdg.configFile."helix/config.toml".source;
        ".config/git/config" = home.xdg.configFile."git/config".source;
        ".ssh/config" = home.home.file.".ssh/config".source;
        ".termux/termux.properties" = ./termux.properties;
      };
      script = pkgs.runCommand "termux-config.sh" { } ''
        {
          cat ${./apply}
          ${lib.concatStrings (
            lib.mapAttrsToList (name: source: ''
              echo "put '${name}' << 'END-OF-FILE'"
              sed 's|/nix/store/[^/]*/bin/||g' ${source}
              echo
              echo END-OF-FILE
            '') files
          )}
          echo "profile << 'END-OF-FILE'"
          cat ${./profile.sh}
          echo END-OF-FILE
          echo "program server << 'END-OF-FILE'"
          cat ${./server}
          echo END-OF-FILE
          echo "program fleet-apply << 'END-OF-FILE'"
          cat ${./fleet-apply}
          echo END-OF-FILE
          echo finish
        } > $out
        ! grep -n /nix/store $out
        ${pkgs.runtimeShell} -n $out
      '';
    in
    {
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "termux-config" "exec cat ${script}")
      ];
    };
}
