---
name: fleet-change
description: Make a lasting change to this laptop (a config file, package, service, script or timer) through
  its git repo and `make apply`. Use for any change that should survive a rebuild.
---
# A lasting change to this machine

The machine is made to match `~/Projects/debian-fleet`. Edit the repo, ask Alex to preview and apply, check, commit.

Where a change goes decides which machines get it:

| For | Under |
|---|---|
| this machine only | `hosts/HOST/` (`HOST=` from `/etc/fleet.conf`) |
| laptop | `layers/workstation/` |
| Sway and its programs (laptop) | `layers/sway/` |
| every machine | `common/` |

A file is in exactly one of them, never in two. Anything outside `hosts/HOST/` reaches other machines: say so to Alex,
and leave other hosts alone unless asked.

1. `fleet-status`, and `git status` in the repo. If there is uncommitted work, tell Alex before adding to it.
2. Read `AGENTS.md` and `README.md` there, and `git log -- PATH` for why a file is as it is.
3. Edit:

   | What | Where |
   |---|---|
   | a package | `packages`, under a comment that groups it |
   | a service or timer | `services`, by full unit name; `%u` is the user |
   | a system file | `rootfs/PATH`, for `/PATH`; owned by root |
   | one of Alex's files | `home/PATH`, for `~/PATH`; never secrets |
   | a command | `rootfs/usr/local/bin/NAME`, `chmod 755` |
   | a scheduled job | a `.service` and a `.timer` in `rootfs/etc/systemd/system/` (`fleet-services`) |

   A package or service whose line goes is **removed or stopped** by apply, and so is any package installed by hand.
4. `make check` validates without root. Then ask Alex to run `make plan` in a pane: it needs sudo, shows the exact
   differences, and changes nothing. Read all of it (`pane read 200`). A line you did not expect is someone else's
   change: stop and ask.
5. With Alex's yes, Alex runs `make apply`. It refuses changes that would lock out SSH. Don't work around a refusal.
6. Check that the thing itself works, and that a second `make plan` says "In sync".
7. `git add` the files you changed and commit with `area: what and why`. Push when Alex says so: within
   15 minutes `fleet-pull` applies it, as root, on every machine it touches. Commits here are signed by themselves. For
   what came from the server, Alex runs `fleet-approve`; never do that for them.

Apply restarts or reloads only sshd, sysctl, systemd's units and timers, and the firewall. Anything else needs a restart:
user services and Sway's own programs you can restart yourself; system services Alex does with sudo. Sway: `swaymsg
reload`. tmux: `tmux source-file /etc/tmux.conf`.

Removing a file from `rootfs/` or `home/` leaves it on the machine: delete it there too. Files that apply replaced are in
`/var/backups/fleet/`. To undo a change, `git revert` it and apply again.
