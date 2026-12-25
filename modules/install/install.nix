# The two installers. Both erase a disk, and ask first.
#   install-laptop [HOME.tar.gz]   on the laptop, from the NixOS installer's USB stick
#   install-server [SSH-HOST]      on the laptop, for the server
{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.fleet) user repo checkout;
  machines = config.flake.nixosConfigurations;
  # The commit on GitHub, so that the machine knows which one it runs.
  flake =
    if inputs.self ? rev then "github:${repo}/${inputs.self.rev}" else "path:${inputs.self.outPath}";
  # Of an old home directory: caches, and what this repository now writes itself.
  leaveOut = lib.concatMapStringsSep " " (path: "--exclude='./${path}'") [
    ".cache"
    ".claude/skills/fleet*"
    ".config/foot"
    ".config/gh/config.yml"
    ".config/git/config"
    ".config/helix/config.toml"
    ".config/fuzzel"
    ".config/niri"
    ".config/waybar"
    ".ssh/authorized_keys"
    ".ssh/config"
    ".ssh/config.d/github"
    "Vault/skills/fleet*"
  ];
in
{
  perSystem =
    { pkgs, ... }:
    let
      script =
        name: runtimeInputs:
        pkgs.writeShellApplication {
          inherit name runtimeInputs;
          text =
            lib.replaceStrings
              [
                "@user@"
                "@repo@"
                "@checkout@"
                "@flake@"
                "@leaveOut@"
                "@format@"
                "@loginKeys@"
                "@serverDevice@"
                "@serverDisk@"
                "@serverSystem@"
              ]
              [
                user
                repo
                checkout
                flake
                leaveOut
                (lib.getExe machines.laptop.config.system.build.destroyFormatMount)
                (lib.concatStringsSep "\n" config.fleet.keys.login)
                machines.server.config.disko.devices.disk.main.device
                "${machines.server.config.system.build.diskoScript}"
                "${machines.server.config.system.build.toplevel}"
              ]
              (builtins.readFile ./${name}.sh);
        };
    in
    {
      packages = {
        install-laptop = script "install-laptop" (
          with pkgs;
          [
            git
            gnutar
            gzip
            nixos-install-tools
            util-linux
          ]
        );
        install-server = script "install-server" (
          with pkgs;
          [
            git
            gnutar
            gzip
            nixos-anywhere
            openssh
          ]
        );
      };
    };
}
