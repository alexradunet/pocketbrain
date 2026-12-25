---
name: fleet-change
description: Make a lasting change to this machine (a config file, package, service, script or timer) through its git
  repo and `make apply`. Use for any change that should survive a rebuild.
---
# A lasting change to this machine

The machine is made to match `~/Projects/debian-fleet`. Edit the repo, preview, apply, check, commit. Read
`~/Vault/skills/fleet/machine.md` first, if you have not: who runs what needs root, and what apply does here.

Where a change goes decides which machines get it:

| For | Under |
|---|---|
| this machine only | `hosts/HOST/` (`HOST=` from `/etc/fleet.conf`) |
| a feature (tmux, barec, ...) | its `modules/NAME/`; what needs systemd, in `modules/NAME/systemd/` |
| every machine, and no feature's | `common/` |
| server and laptop: firewall, clock, security updates | `modules/machine/` |
| a computer with a screen (the laptop) | `modules/workstation/`, and `modules/sway/` for Sway and its programs |

The file `fleet` says which modules each machine uses. A new feature is a new directory in `modules/`, named there. A
file is in exactly one place, never in two. Anything outside `hosts/HOST/` can reach other machines: say so to Alex, and leave other hosts alone unless asked.

1. `fleet-status`, and `git status` in the repo. If there is already drift or uncommitted work, tell Alex before adding
   to it.
2. Read `AGENTS.md` and `README.md` there, and `git log -- PATH` for why a file is as it is.
3. Edit:

   | What | Where |
   |---|---|
   | a package | `packages`, under a comment that groups it |
   | a service or timer | `services`, by full unit name; `%u` is the user. Not on droid, which has no systemd |
   | a system file | `rootfs/PATH`, for `/PATH`; owned by root |
   | one of Alex's files | `home/PATH`, for `~/PATH`; never secrets |
   | a command | `rootfs/usr/local/bin/NAME`, `chmod 755` |
   | a scheduled job | see `fleet-services` |

   A package or service whose line goes is **removed or stopped** by apply, and so is any package installed by hand.
   What came with the image stays (`/var/lib/fleet/baseline`). Never write the user's name into a file: `%u` in
   `services`, `$HOME` or `id -un` in a script.
4. `make check` validates without root, and `make diff` shows what changes on each host. `make plan` needs root;
   it shows this machine's exact differences and changes nothing. Read all of it. A line you did not expect is someone else's change: stop and ask.
5. Show Alex the plan and get a yes, then `make apply`, which needs root too. Where a mistake could lock Alex out,
   apply refuses. Don't work around a refusal.
6. Check that the thing itself works, then that a second `make plan` says "In sync", and `fleet-status`.
7. `git add` the files you changed and commit with `area: what and why`. Push when Alex says so: within
   15 minutes `fleet-pull` applies it, as root, on every machine it touches.
   For another machine, `make try HOST=laptop` lets that one try the commit before `main` (README: Trying a commit on
   one machine); that too only when Alex says so.

Apply restarts little by itself: `machine.md` says what, and how to restart the rest. tmux: `tmux source-file
/etc/tmux.conf`.

A file removed from `rootfs/` or `home/` is deleted from the machine too. Files that apply replaced or deleted are in
`/var/backups/fleet/`. To undo a change, `git revert` it and apply again.
