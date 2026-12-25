# Claude Code, as nixpkgs has it: it comes with the daily update of flake.lock. Log in once per machine.
{
  nixos.base =
    { lib, pkgs, ... }:
    {
      nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "claude-code";
      environment.systemPackages = [ pkgs.claude-code ];
    };
}
