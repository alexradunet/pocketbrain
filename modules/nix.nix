# Nix itself, and which version of this repository a machine runs.
{ inputs, ... }:
{
  nixos.base = {
    system = {
      # The commit, "COMMIT-dirty" with uncommitted changes: nixos-version --configuration-revision
      configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
      stateVersion = "26.11"; # the release this began with; never raise it
    };
    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        auto-optimise-store = true;
      };
      channel.enable = false;
      # Old generations stay bootable for a month.
      gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 30d";
      };
    };
    # `nix shell nixpkgs#NAME` uses the nixpkgs of this flake.
    nixpkgs.flake.source = inputs.nixpkgs.outPath;
  };
}
