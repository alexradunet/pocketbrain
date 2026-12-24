---
name: fleet-change
description: Make a lasting change to droid, the tablet (a config file, package, service, script or timer) through its
  git repo and `make apply`. Use for any change that should survive a rebuild.
---
# A lasting change to droid

The machine is made to match `~/Projects/debian-fleet`. Edit the repo, preview, apply, check, commit.
Paths below are inside `hosts/droid/`. What every machine should have goes at the same path in `common/` instead, never
in both. The other hosts, and `layers/`, reach other machines: leave them alone unless Alex asks.

1. `fleet-status`. If there is already drift or uncommitted work, tell Alex before adding to it.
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
   What came with the image stays (`/var/lib/fleet/baseline`). Never write `droid` or `users` into a file: use `%u` in
   `services`, and `$HOME` or `id -un` in scripts.
4. `make plan` shows the exact differences and changes nothing. Read all of it. A line you did not expect is someone
   else's change: stop and ask.
5. Show Alex the plan and get a yes, then `make apply`. Don't work around a refusal.
6. Check that the thing itself works, then `make plan` (it should say "In sync") and `fleet-status`.
7. `git add` the files you changed and commit with `area: what and why`. Push when Alex says so.

Apply restarts or reloads only sysctl and systemd's units and timers. Restart anything else yourself (`fleet-services`).
tmux: `tmux source-file /etc/tmux.conf`.

Removing a file from `rootfs/` or `home/` leaves it on the machine: delete it there too. Files that apply replaced are in
`/var/backups/fleet/`. To undo a change, `git revert` it and apply again.

To try something first, do it by hand, then either put it in the repo or undo it before you finish.
