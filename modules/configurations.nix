# What a machine is made of. A feature adds to one or more of these modules, and a host picks them:
#   base    every machine        pc    a computer with a screen        server    reached over SSH
# `nixos.*` holds NixOS modules, `home.*` Home Manager ones (the user's own files). A host of its own is
# `hosts.NAME`; it becomes nixosConfigurations.NAME, and its name is its hostname.
{
  config,
  inputs,
  lib,
  ...
}:
let
  module = lib.mkOption {
    type = lib.types.deferredModule;
    default = { };
  };
in
{
  options = {
    nixos = lib.genAttrs [ "base" "pc" "server" ] (_: module);
    home = lib.genAttrs [ "base" "pc" "server" ] (_: module);
    hosts = lib.mkOption {
      type = lib.types.lazyAttrsOf lib.types.deferredModule;
      default = { };
    };
  };

  config = {
    systems = [ "x86_64-linux" ];

    flake.nixosConfigurations = lib.mapAttrs (
      name: host:
      inputs.nixpkgs.lib.nixosSystem {
        modules = [
          config.nixos.base
          host
          {
            networking.hostName = name;
            nixpkgs.hostPlatform = "x86_64-linux";
          }
        ];
      }
    ) config.hosts;

    # `nix flake check` builds every machine.
    perSystem =
      { pkgs, ... }:
      {
        checks = lib.mapAttrs (
          _: machine: machine.config.system.build.toplevel
        ) config.flake.nixosConfigurations;
        formatter = pkgs.nixfmt-tree;
      };
  };
}
