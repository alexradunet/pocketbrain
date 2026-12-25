---
name: fleet
description: What this machine is (Debian in Termux on Alex's Android tablet: /etc/fleet.conf says
  HOST=droid), where things are and what to ask first. Read before any task about this machine, its config, software or
  files.
---
# droid, the tablet

Debian 13 (glibc, apt) in proot, inside the Termux app (`proot-distro`), in tmux. No GUI. You run as `alex`; root is
`sudo -n COMMAND`, without a password. Alex's other machines (server, laptop) come from the same repo but
are set up differently: check `/etc/fleet.conf`.

It is not a virtual machine: proot only makes a folder of Termux look like a whole system. So:

- **There is no systemd**: no `systemctl`, no journal, no services. `fleet-timers` runs the scheduled jobs
  (`fleet-services`).
- **Root is pretended.** It installs packages and edits `/etc`, but cannot mount, use a firewall, or change the kernel
  or the network. As root every file looks like root's own: check owners as `alex`.
- Android owns the kernel, network, clock, sound and screen. There is no SSH server or firewall here.
- Everything ends when the session that started it closes, or when Android stops Termux.
- Termux's own files are visible under `/data/data/com.termux`, and perhaps Alex's under `/sdcard`: leave both alone
  unless Alex asks.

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

- anything that touches Termux's or Android's own files, `sudo` or the group `sudo`;
- `apt full-upgrade`, ending the session, removing packages, deleting or overwriting Alex's files;
- `git push`, publishing a release, or sending files or notes anywhere.

## Secrets

Never print these, or a file that holds them: `~/.profile` (it has the API key), `~/.ssh`, `env`. What you read goes to
the model provider. Search such a file for the one line you need, without its value. Never put a secret in a repo, in
the Vault or in your memory.

## Changing these skills

`fleet*` skills are copied from `home/Vault/skills/` in the repo, under `hosts/droid/` or `common/`. Edit them there and
apply; an edit in `~/Vault/skills` is overwritten.
