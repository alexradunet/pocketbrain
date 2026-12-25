# nix-fleet

Alex's two machines, whole, in one [NixOS](https://nixos.org) flake: `server`, a VPS reached over SSH, and `laptop`,
with niri.

```
flake.nix            the inputs; imports everything in modules/
modules/
  configurations.nix what a machine is made of: nixos.base, .pc, .server, and home.* for the user's files
  hosts/             what only one machine has: disk, boot, hardware
  ssh.nix            who gets in where
  fleet-pull.nix     how a push reaches the machines
  install/           the two installers
  ...                a file or folder per feature
```

It follows the [dendritic pattern](https://github.com/mightyiam/dendritic): every `.nix` file is a module of one
configuration, holds one feature for all machines, and is imported by being there. To add a feature, add a file.

## Use

```sh
fleet-status                              # how is this machine?
sudo nixos-rebuild test --flake .         # try what is here, until the next boot
sudo nixos-rebuild switch --flake .       # keep it
sudo nixos-rebuild switch --rollback      # go back; older ones are in the boot menu
nix build -L .#machines-test              # both machines in VMs: logins, vault, niri, tools
nix shell nixpkgs#NAME                    # a program, for now only
```

`git add` new files first: Nix does not see untracked ones.

**Updates come by themselves.** Every 15 minutes `fleet-pull` takes the newest `main` from GitHub and switches to it
(`sudo fleet-pull` does it now). Every night GitHub updates `flake.lock`, builds both machines, and commits it if they
build: newer packages, security fixes included. Nothing reboots by itself; `fleet-status` says when a new kernel waits.

`fleet-pull` waits, and says why in the `inbox`, while a machine runs something that is not on `main`, and when logins,
sudo, the firewall or the network would change. For those, look, and `nixos-rebuild switch` yourself.

Whoever can push to `main` is root on both machines: the GitHub account, the server's deploy key, and the nightly update.

## Install the laptop

This erases it. Do it before the server, and keep the Debian server running meanwhile.

1. **Copy the home directory to a USB disk**, without fail: the SSH key in it is the way in to the server. Close
   LibreWolf first.
   ```sh
   tar -C ~ --exclude=./.cache -czf /media/usb/home.tar.gz . && tar -tzf /media/usb/home.tar.gz | grep id_ed25519
   ```
2. Start the laptop from a USB stick with the [minimal NixOS ISO](https://nixos.org/download/#nixos-iso). Do not run
   its own installer. Secure Boot must be off.
3. Join the Wi-Fi with `nmtui`, and mount the disk with the copy: `lsblk`, then `sudo mount /dev/sdX1 /mnt2` (after
   `sudo mkdir /mnt2`).
4. ```sh
   sudo nix --extra-experimental-features 'nix-command flakes' run \
     github:alexradunet/nix-fleet#install-laptop -- /mnt2/home.tar.gz
   ```
   It shows the disk and asks before it erases, then asks for the disk's passphrase and, at the end, your password.
5. `reboot`. Log in on the first console: it becomes niri. Wi-Fi: `nmtui`. Then `fleet-status`, `gh auth login` (Keys), and `ssh server`.

## Install the server

From the laptop, once it runs NixOS and `ssh server` works:

```sh
cd ~/Projects/nix-fleet && git pull && nix run .#install-server
```

It builds the new system, copies the server's home directory, SSH host keys and `/etc/wireguard` to
`~/server-backup-DATE`, erases the disk, installs, and puts them back: `~/Vault.git`, the deploy keys and barec's
settings included. Of a fresh Debian, where the login is not `alex`, it keeps only the host keys and `/etc/wireguard`.
Anything else on the server is gone. It takes some minutes, and at the end `ssh server` works as before.

If it does not come back: OVHcloud's console, or its rescue mode, and the copy. Delete the copy when all is well.

## The tablet

An Android tablet is no machine of this flake, but a client: [Termux](https://github.com/termux/termux-app#installation)
(from F-Droid or GitHub), with this Helix, git and SSH configuration, so that it also works offline. The server makes a
script of them, `termux-config`, and the tablet runs it. Once, in Termux:

1. ```sh
   pkg upgrade && pkg install openssh
   ssh-keygen -t ed25519 -C alex@tablet     # with a passphrase
   mkdir -p ~/.ssh/config.d
   ```
2. Put `~/.ssh/id_ed25519.pub` in `modules/ssh.nix` (Keys), and the server's address in `~/.ssh/config.d/server`, as on
   the laptop.
3. ```sh
   ssh -F ~/.ssh/config.d/server server termux-config > setup && sh setup
   ```

From then on `server` opens a terminal on the server, which goes on when the connection ends, and `fleet-apply` takes in
what changed here. To work offline: `gh auth login`, then `gh repo clone alexradunet/nix-fleet ~/Projects/nix-fleet`; commit there,
and push when there is a connection. Nothing builds on the tablet: there is no Nix.

`~/Vault` syncs there too (Vault, "For a new machine"), every 5 minutes while a terminal is open: Android has no timers for
Termux. Before you close it, `vault-sync` does it at once.

## Keys

Only the server takes SSH logins: keys only, never root, and only those in `modules/ssh.nix`. `~/.ssh/authorized_keys`
does not count.

| Key | Where | Opens |
| --- | --- | --- |
| `~/.ssh/id_ed25519` | laptop, and the tablet its own | the server |
| `~/.config/gh/hosts.yml` | laptop, and the server once logged in | the GitHub account: a token, from `gh auth login` |
| `~/.ssh/vault` | laptop, and the tablet its own | only the server's `Vault.git` |
| `~/.ssh/github-REPO` | server | pushing to that one repository (a deploy key) |

A new or replaced key: put the `.pub` in `modules/ssh.nix`, push, and `nixos-rebuild switch` on the server, where
`fleet-pull` waits for you with this. Keep a working login open until the new one is tried.

The server's address is not in this public repository but in `~/.ssh/config.d/server` on the laptop:

```
Host server
    HostName ADDRESS
    User alex
```

Git talks to GitHub over HTTPS. `gh` logs it in, once on each machine, without an SSH key; `workflow` is for changes to
`.github/workflows`:

```sh
gh auth login --hostname github.com --git-protocol https --web --scopes workflow
```

The token is in that file as plain text; `gh auth logout` takes it away here, and GitHub's settings (Applications) for
good. The laptop's disk is encrypted. The server faces the internet, and whoever gets into it has the token too: a
fine-grained one for only these repositories (`gh auth login --with-token`) opens less.

Pushing from the server needs no such login, but deploy keys: there, push to `github-fleet:alexradunet/nix-fleet.git` or
`github-barec:alexradunet/barec.git`.

## Vault

`vault-sync` keeps `~/Vault` the same on both machines every 5 minutes, through `~/Vault.git` on the server. On a
conflict it stops and leaves a note in the inbox: `cd ~/Vault && git pull --rebase`. History is never rewritten. For a new
machine: `vault-sync key`, its key in `modules/ssh.nix`, then `vault-sync join alex@server`.

What stays out of git is in `modules/vault/gitignore`.

## barec

`Super+a` opens [barec](https://github.com/alexradunet/barec) in a window; on the server, `barec-window` does. It is an input of the flake: Nix
builds it from barec's `main`, runs its tests, and the nightly update brings its newest commit. Its settings
are made on the server, in `~/.config/barec/config.json`, and the vault carries them to the laptop, with the API key in
`~/Vault/.barec/env/`. That key is in the vault's history for good: revoke it at its provider if it leaks.

To build a change to barec: `nix build` in `~/Projects/barec`, or `nix develop` there, then `make`. To try it on this
machine before it is pushed, add `--override-input barec ~/Projects/barec` to `nixos-rebuild`. What barec and Claude
Code know about these machines is in `modules/skills/`.

## Not managed here

SSH private keys, WireGuard, passwords, Wi-Fi networks, and what programs keep in the home directory.
