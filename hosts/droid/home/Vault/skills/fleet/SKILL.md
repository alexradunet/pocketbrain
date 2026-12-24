---
name: fleet
description: What this machine is (Debian in the Terminal app of Alex's Android tablet: /etc/fleet.conf says
  HOST=droid), where things are and what to ask first. Read before any task about this machine, its config, software or
  files.
---
# droid, the tablet

Debian 13 (glibc, systemd, apt) in a virtual machine that Android runs, shown in Android's Terminal app, in tmux. No
GUI. The user is **`droid`**, not `alex`, and its group is `users`: never write either name into a file of the repo.
Root is `sudo -n COMMAND`, without a password. Alex's other machines (server, desktop, laptop) come from the same repo but
are set up differently: check `/etc/fleet.conf`.

Android owns the hardware: the kernel, the network, the clock, the sound and the screen are its own, and nothing from
outside can reach this machine, so there is no SSH server or firewall here. **The Terminal app needs what came with the
image** (`ttyd`, `forwarder-guest`, `weston`, and the other services of Android's own): never stop, disable, remove or
change them. If they break, Alex has no way in but to reset Android's Linux environment.

## Before you act

- Run **`fleet-status`** before and after a change: services, disk, errors, updates, drift. What you remember about the
  state may be old.
- The whole configuration is a git repo, **`~/Projects/debian-fleet`**. Its `AGENTS.md` and `README.md` bind you.
  Lasting changes go through it, never by hand (skill `fleet-change`): `make apply` undoes hand edits.

## Where things are

| What | Where |
|---|---|
| This machine's configuration | `~/Projects/debian-fleet` |
| barec | a release in `~/.local/bin`, updated daily by `barec-update` |
| Alex's notes, your memory and skills | `~/Vault`, kept in step with the other machines by `vault-sync` |
| Your settings | `~/.config/barec/config.json` |

Alex usually talks to you in a tmux sidebar (`Ctrl+b a`, `barec-sidebar`), where you start in `~/Vault`. On a tablet
screen it is narrow: keep answers short.

Tools here: `hx` (Helix), `tmux` (prefix Ctrl+b), `clip`, `pane`, `git`, `gh`, `curl`, `make`, `gcc`, and man pages.
Don't count on Python or `jq`: check first. `/bin/sh` is dash, so scripts for it must not use bash's extras.

## Ask Alex first

Say what you will run and why, then wait for a yes:

- anything that touches Android's own services, `sudo` or the group `sudo`;
- `apt full-upgrade`, a reboot, removing packages, deleting or overwriting Alex's files;
- `git push`, publishing a release, or sending files or notes anywhere.

## Secrets

Never print these, or a file that holds them: `~/.profile` (it has the API key), `~/.ssh`, `env`. What you read goes to
the model provider. Search such a file for the one line you need, without its value. Never put a secret in a repo, in
the Vault or in your memory.

## Changing these skills

`fleet*` skills are copied from `home/Vault/skills/` in the repo, under `hosts/droid/` or `common/`. Edit them there and
apply; an edit in `~/Vault/skills` is overwritten.
