# Termux on the Android tablet: a client of the server, that can also edit offline. It has no Nix, so the server
# makes a script of what is configured here for every machine, and the tablet runs it (README: The tablet):
#   termux-config    on the server: print that script
#   fleet-apply      on the tablet: fetch it, and apply it
#   server           on the tablet: a terminal on the server that connects again by itself
#   vault-sync       on the tablet: as on the others; vault-watch runs it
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
        ".config/vault-sync.gitignore" = config.environment.etc."vault-sync.gitignore".source;
        ".ssh/config" = home.home.file.".ssh/config".source;
        ".termux/termux.properties" = ./termux.properties;
      };
      programs = {
        inbox = ../status/inbox;
        # Android has no /etc of ours, and calls every device localhost.
        vault-sync = pkgs.runCommand "vault-sync" { } ''
          substitute ${../vault/vault-sync} $out \
            --replace-fail 'core.excludesFile /etc/vault-sync.gitignore' 'core.excludesFile "$HOME/.config/vault-sync.gitignore"' \
            --replace-fail 'host=$(hostname)' 'host=tablet'
        '';
        server = ./server;
        fleet-apply = ./fleet-apply;
        vault-watch = ./vault-watch;
      };
      each = f: set: lib.concatStrings (lib.mapAttrsToList f set);
      script = pkgs.runCommand "termux-config.sh" { } ''
        {
          cat ${./apply}
          ${each (name: source: ''
            echo "put '${name}' << 'END-OF-FILE'"
            sed 's|/nix/store/[^/]*/bin/||g' ${source}
            echo
            echo END-OF-FILE
          '') files}
          ${each (name: source: ''
            echo "program ${name} << 'END-OF-FILE'"
            cat ${source}
            echo END-OF-FILE
          '') programs}
          echo "profile << 'END-OF-FILE'"
          cat ${./profile.sh}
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
