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
    repo = fact "alexradunet/debian-fleet"; # on GitHub
    checkout = fact "Projects/debian-fleet"; # below the home directory
  };
}
