# barec, Alex's AI harness, built from its own repository at the commit in flake.lock.
# Its settings are made on the server, and ~/Vault carries them to the others (barec-config).
{ inputs, ... }:
{
  nixos.base =
    { pkgs, ... }:
    {
      environment = {
        systemPackages = [
          inputs.barec.packages.${pkgs.stdenv.hostPlatform.system}.default
          (pkgs.writeScriptBin "barec-config" (builtins.readFile ./barec-config))
          (pkgs.writeScriptBin "barec-sidebar" (builtins.readFile ./barec-sidebar))
        ];
        # The API key, for every login shell.
        loginShellInit = builtins.readFile ./barec.sh;
      };
    };
}
