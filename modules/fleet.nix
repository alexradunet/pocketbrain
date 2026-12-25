# The facts that more than one file needs. This repository is public: no addresses, no secrets.
{ lib, ... }:
let
  fact =
    default:
    lib.mkOption {
      type = lib.types.str;
      inherit default;
    };
in
{
  options.fleet = {
    user = fact "alex";
    email = fact "alex@alexradu.net";
    repo = fact "alexradunet/nix-fleet"; # on GitHub
    checkout = fact "Projects/nix-fleet"; # below the home directory
  };
}
