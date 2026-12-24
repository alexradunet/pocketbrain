---
name: fleet
description: What this machine is (Alex's laptop or desktop: /etc/fleet.conf says HOST=laptop or HOST=desktop), where
  things are and what to ask first. Read before any task about this machine, its config, software or files.
---
# The laptop or the desktop

One of Alex's own computers: Debian 13 (glibc, systemd, apt) with Sway, the screen in front of Alex. `HOST=` in
`/etc/fleet.conf` says which. Both come from the same repo and are set up nearly alike. You run as `alex`.

**You cannot use root here.** `sudo` asks for Alex's password, and you must never ask for it or handle it. `sudo -n`
fails, and that is expected. When something needs root, say exactly what to run and why, and ask Alex to run it in a
pane (`fleet-panes` can put the command there without Enter). Then read the result.

## Before you act

- Run **`fleet-status`** before and after a change: services, disk, errors, updates. Its drift check needs root, so here
  it says it failed: ask Alex for `make plan` when drift matters. What you remember about the state may be old.
- The whole configuration is a git repo, **`~/Projects/debian-fleet`**. Its `AGENTS.md` and `README.md` bind you.
  Lasting changes go through it, never by hand (skill `fleet-change`): `make apply` undoes hand edits.

## Where things are

| What | Where |
|---|---|
| This machine's configuration | `~/Projects/debian-fleet` |
| barec | a release in `~/.local/bin`, updated daily by `barec-update` |
| Alex's notes, your memory and skills | `~/Vault` |
| Your settings | `~/.config/barec/config.json` |

Alex usually talks to you in a tmux sidebar (`Ctrl+b a`, `barec-sidebar`), where you start in `~/Vault`.

Tools here: `hx` (Helix), `tmux` (prefix Ctrl+b), `foot` (the terminal), `clip`, `pane`, `git`, `gh`, `curl`, `make`,
`nmcli` (Wi-Fi), `bluetoothctl`, `wpctl` (sound), `brightnessctl`, `grim` and `slurp` (screenshots), and man pages.
Don't count on Python or `jq`: check first. `/bin/sh` is dash, so scripts for it must not use bash's extras.

## Ask Alex first

Say what you will run and why, then wait for a yes:

- anything that touches sshd, the firewall, the network, `sudo` or the group `sudo`, `authorized_keys`;
- `apt full-upgrade`, a reboot, removing packages, deleting or overwriting Alex's files;
- `git push`, publishing a release, or sending files or notes anywhere.

## Secrets

Never print these, or a file that holds them: `~/.profile` (it has the API key), `~/.ssh`, `/etc/wireguard`, `env`,
browser profiles. What you read goes to the model provider. Search such a file for the one line you need, without its
value. Never put a secret in a repo, in the Vault or in your memory.

## Changing these skills

`fleet*` skills are copied from `home/Vault/skills/` in the repo: `layers/workstation/` for laptop and desktop,
`common/` for every machine. Edit them there and apply; an edit in `~/Vault/skills` is overwritten.
