---
name: pocketbrain
description: What pocketbrain is (Alex's Alpine VPS, the machine you run on when `hostname` says pocketbrain), where
  things are and what to ask first. Read before any task about this machine, its config, software or files.
---
# pocketbrain

Alex's OVHcloud VPS: Alpine Linux (musl, BusyBox, OpenRC, apk), reached over SSH, in tmux. No systemd, no GUI, no
sudo. You run as `alex`; root is `doas -n COMMAND`, without a password, and logged in `/var/log/messages`.
Only when `hostname` prints `pocketbrain`: Alex's other machines are different systems.

## Before you act

- Run **`pocketbrain-status`** before and after a change: services, disk, errors, updates, drift. It is read-only and
  takes a second. What you remember about the state may be old.
- The whole configuration is a git repo, **`~/Projects/alpine-fleet`**. Its `AGENTS.md` and `README.md` bind you.
  Lasting changes go through it, never by hand (skill `pocketbrain-change`): `make apply` undoes hand edits.
- `inbox` shows notes waiting for Alex, left by a daily check without AI. When he asks what is new, read them and explain;
  once he has dealt with one or says to drop it, run `inbox done`, which puts all of them away.

## Where things are

| What | Where |
|---|---|
| This machine's configuration | `~/Projects/alpine-fleet` |
| barec's own source | `~/Projects/barec`; the barec you run is a release in `~/.local/bin`, updated by `barec-update` |
| Alex's wiki, your memory and skills | `~/Vault`, a git repo that is not uploaded anywhere |
| Your settings | `~/.config/barec/config.json` |

Alex usually talks to you in a tmux sidebar (`Ctrl+b a`, `barec-sidebar`), where you start in `~/Vault`.

Tools here: `hx` (Helix, the editor), `tmux` (prefix Ctrl+b), `clip` (copy a file or stdin), `pane` (read or paste into
other panes), `git`, `curl`, `make`, `gcc`. No Python, no `jq`, no man pages: use `COMMAND --help`. Many commands are
BusyBox versions with fewer options than GNU's, so check `--help` before using a rarer flag, and never write a file from
a command that may have failed.

## Ask Alex first

Say what you will run and why, then wait for a yes:

- anything that could cut off SSH: sshd, the firewall, the network, `doas`, his `authorized_keys`;
- `apk upgrade`, a reboot, removing packages, deleting or overwriting his files;
- `git push`, publishing a release, or sending his files or notes anywhere.

SSH is the normal way in. If it breaks, he needs OVHcloud's console.

## Secrets

Never print these, or a file that holds them: `~/.profile` (it has the OpenRouter key), `~/.ssh`, `/etc/wireguard`,
`env`. What you read goes to the model provider. Search such a file for the one line you need, without its value.
Never put a secret in a repo, in the Vault or in your memory.

## Changing these skills

`pocketbrain*` skills are copied from `home/Vault/skills/` in the repo, under `hosts/pocketbrain/` or `common/`. Edit them there and apply; an edit
in `~/Vault/skills` is overwritten.
