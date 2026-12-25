---
name: fleet-change
description: Make a lasting change to this machine (install a program, a setting, a service, a scheduled job) through its
  NixOS repository. Use for any change that should survive, and when Alex wants a program or an update.
---
# A lasting change to this machine

Everything is in `~/Projects/debian-fleet`, as NixOS modules. Read its `AGENTS.md` first.

1. `fleet-status`, and `git status` in the repository. If there is uncommitted work, tell Alex before adding to it.
2. Find the feature's file in `modules/`, or make a new one: every `.nix` file there is imported by itself. A feature
   adds to `nixos.base` (every machine), `nixos.pc` (the laptop) or `nixos.server`, and for the user's files to `home.*`.
   What only one machine has is in `modules/hosts/`.
   - Is there a NixOS option? Use that before a package, a file or a script: <https://search.nixos.org/options>.
   - A program: `nix search nixpkgs WORD`, then `environment.systemPackages`. First ask whether something installed
     already does the job. Alex counts every package as a cost.
3. `git add` new files: Nix does not see untracked ones. `nix fmt`, then
   `nixos-rebuild build --flake .` and `nix store diff-closures /run/current-system ./result` show, without root, what
   would change.
4. Show Alex that and get a yes, then `sudo nixos-rebuild test --flake .`: it runs until the next boot. If it is good,
   the same with `switch`.
5. Check that the thing itself works, then `fleet-status`.
6. Commit with `area: what and why`. Push when Alex says so: within 15 minutes `fleet-pull` puts it on every machine.
   While there are uncommitted changes, or commits that are not pushed, `fleet-pull` leaves this machine alone.

To undo: `sudo nixos-rebuild switch --rollback`, and `git revert`.

Newer packages come by themselves: GitHub updates `flake.lock` every night, once both machines build with it. By hand:
`nix flake update nixpkgs`. A new NixOS release is its own project: only when Alex asks.
