---
name: fleet
description: What this machine is (one of Alex's Debian machines; /etc/fleet.conf says which), where things are and
  what to ask first. Read before any task about this machine, its config, software or files.
---
# This machine

One of Alex's machines. All run Debian 13 and all are made from one git repo: `server` (a VPS, reached over SSH),
`laptop` (Sway) and `droid` (Debian in Termux on the tablet). `HOST=` in `/etc/fleet.conf` says which this is. They are
set up differently, so:

**Read `~/Vault/skills/fleet/machine.md` now.** It says what this machine is, how root works here, what else to ask
Alex first, and what the other `fleet-*` skills do differently here. Those skills write a command that needs root as
`sudo COMMAND`; `machine.md` says whether you run it or Alex does.

## Before you act

- Run **`fleet-status`** before and after a change: services, disk, errors, updates, drift. It is read-only and takes a
  second. What you remember about the state may be old.
- The whole configuration is a git repo, **`~/Projects/debian-fleet`**. Its `AGENTS.md` and `README.md` bind you.
  Lasting changes go through it, never by hand (skill `fleet-change`): `make apply` undoes hand edits.
- `inbox` shows notes waiting for Alex, left by a daily check without AI. When asked what is new, read them and explain;
  once Alex has dealt with one or says to drop it, run `inbox done`, which puts all of them away.

## Where things are

| What | Where |
|---|---|
| This machine's configuration | `~/Projects/debian-fleet` |
| barec, the program you are | a release in `~/.local/bin`, updated daily by `barec-update` |
| Alex's notes, your memory and skills | `~/Vault`, kept in step with the other machines by `vault-sync` |
| Your settings | `~/.config/barec/config.json`; set on the server, and the vault carries them to the others |

Alex usually talks to you in a tmux sidebar (`Ctrl+b a`, `barec-sidebar`), where you start in `~/Vault`.

Tools on every machine: `hx` (Helix, the editor), `tmux` (prefix Ctrl+b), `clip` (copy a file or stdin), `pane` (read or
paste into other panes), `git`, `curl`, `jq`, `make`, `gcc`, and man pages. Don't count on Python: check first.
`/bin/sh` is dash, so scripts for it must not use bash's extras.

## Ask Alex first

Say what you will run and why, then wait for a yes:

- `apt full-upgrade`, a reboot, removing packages, deleting or overwriting Alex's files;
- `git push`, publishing a release, or sending files or notes anywhere;
- what `machine.md` adds for this machine.

## Secrets

Never print these, or a file that holds them: `~/.profile`, `~/.ssh`, `~/Vault/.barec/env` (the API key), `env`, and
what `machine.md` adds. What you read goes to the model provider. Search such a file for the one line you need, without
its value. Never put a secret in a repo, in your memory, or anywhere in the Vault but that folder.

## Changing these skills

`fleet*` skills are copied from `home/Vault/skills/` in the repo; an edit in `~/Vault/skills` is overwritten. Each thing
is written once: what holds on every machine in `modules/fleet-tools/` (`fleet-panes` in `modules/tmux/`), what holds
where there is systemd in its `systemd/` part, and what holds on one machine in its `fleet/machine.md` (`hosts/server/`, `modules/workstation/` for the laptop,
`hosts/droid/`). Edit them there and apply.
