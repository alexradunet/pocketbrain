{
  nixos.pc =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.librewolf ];
    };
}
