# nix-fleet: Alex's laptop, on NixOS

It configures one machine for now:

- **laptop**: niri on its own hardware.

The server (an OVHcloud VPS) comes later, and is not configured here yet. What it will be made of is: `nixos.server` and
`home.server`, in the features. Then it needs only a `modules/hosts/server.nix` that picks them, and an installer; the old
ones are in commit `36594f1`. Keep the server parts of a feature working, but do not add a host for it unasked.

`hostname` says which machine you are on. Unless Alex names another target, a request means the machine you are on. If
`/etc/os-release` says Debian, that machine has not been moved yet: nothing here applies to it, and its configuration is
the last Debian commit, `fb4784e`.

## The dendritic pattern

Every `.nix` file in `modules/` is a flake-parts module, imported by itself (import-tree). So:

- **One file is one feature**, for every machine it concerns, and its path names the feature. A script or config file
  lies beside it.
- A feature adds to `nixos.base` (every machine), `nixos.pc` (the laptop) or `nixos.server`, and for the user's own files
  to `home.base`, `home.pc` or `home.server`. These merge. Don't add more names, or `enable` options: being there is on.
- What only one machine has is in `modules/hosts/NAME.nix`.
- What files share is an option of the top level, such as `config.fleet.user`. Never `specialArgs`, and no path imports
  between `.nix` files.
- Never hardcode the user: `config.fleet.user`.
- Prefer a NixOS or Home Manager option to a package, and a package to a script.

## Work

- `git add` new files: Nix does not see untracked ones.
- `nix fmt`; `nixos-rebuild build --flake .` builds without root; `nix flake check` builds every machine.
- `nix build -L .#machines-test` starts the laptop and a server made of those parts in VMs, and tests logins, the vault,
  niri and the tools. Run it after a change to any of those.
- `sudo nixos-rebuild test --flake .` runs a change until the next boot, `switch` for good, `switch --rollback` goes back.
- `fleet-status` says how the machine is.

**A push to `main` changes every machine**, without anyone looking: `fleet-pull` switches to it as root within 15 minutes.
Push only when Alex asks, and only what has been built and works on the machine it was made on.

This repository is public, and so is everything Nix builds on a machine: no secrets, no addresses.

On the laptop sudo needs Alex's password: ask Alex to run the command. Before a change to SSH, the firewall or the
network, make sure that a key in `modules/ssh.nix` still gets in. A reboot, a new NixOS release and the installer (it
erases a disk) only when Alex clearly asks for them.
