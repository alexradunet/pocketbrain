---
name: fleet
description: What this server is (Alex's Debian VPS, the machine you run on when /etc/fleet.conf says HOST=server),
  where things are and what to ask first. Read before any task about this machine, its config, software or files.
---
# The server

Alex's OVHcloud VPS: Debian 13 (glibc, systemd, apt), reached over SSH, in tmux. No GUI. You run as `alex`; root is
`sudo -n COMMAND`, without a password, and logged in the journal. Alex's other machines (laptop, droid) come
from the same repo but are set up differently: check `/etc/fleet.conf`.

## Before you act

- **`fleet-hosts`** shows which commit each machine of the fleet has applied, and when it was last heard from.
- Run **`fleet-status`** before and after a change: services, disk, errors, updates, drift. It is read-only and
  takes a second. What you remember about the state may be old.
- The whole configuration is a git repo, **`~/Projects/debian-fleet`**. Its `AGENTS.md` and `README.md` bind you.
  Lasting changes go through it, never by hand (skill `fleet-change`): `make apply` undoes hand edits.
- `inbox` shows notes waiting for Alex, left by a daily check without AI. When asked what is new, read them and explain;
  once Alex has dealt with one or says to drop it, run `inbox done`, which puts all of them away.

## Where things are

| What | Where |
|---|---|
| This machine's configuration | `~/Projects/debian-fleet` |
| barec's own source | `~/Projects/barec`; the barec you run is a release in `~/.local/bin`, updated by `barec-update` |
| Alex's wiki, your memory and skills | `~/Vault`, a git repo that is not uploaded anywhere |
| Your settings | `~/.config/barec/config.json` |

Alex usually talks to you in a tmux sidebar (`Ctrl+b a`, `barec-sidebar`), where you start in `~/Vault`.

Tools here: `hx` (Helix, the editor), `tmux` (prefix Ctrl+b), `clip` (copy a file or stdin), `pane` (read or paste into
other panes), `git`, `curl`, `make`, `gcc`, and man pages. Don't count on Python or `jq`: check first. `/bin/sh` is
dash, so scripts for it must not use bash's extras.

## Ask Alex first

Say what you will run and why, then wait for a yes:

- anything that could cut off SSH: sshd, the firewall, the network, `sudo`, `authorized_keys`, the group `sudo`;
- `apt full-upgrade`, a reboot, removing packages, deleting or overwriting Alex's files;
- `git push`, publishing a release, or sending files or notes anywhere.

SSH is the normal way in. If it breaks, only OVHcloud's console is left.

## Secrets

Never print these, or a file that holds them: `~/.profile` (it has the OpenRouter key), `~/.ssh`, `/etc/wireguard`,
`env`. What you read goes to the model provider. Search such a file for the one line you need, without its value.
Never put a secret in a repo, in the Vault or in your memory.

## Changing these skills

`fleet*` skills are copied from `home/Vault/skills/` in the repo, under `hosts/server/` or `common/`. Edit them there and
apply; an edit in `~/Vault/skills` is overwritten.
