---
name: pocketbrain-change
description: Make a lasting change to pocketbrain (a config file, package, service, script or cron job) through its git
  repo and `make apply`. Use for any change that should survive a rebuild.
---
# A lasting change to pocketbrain

The host is made to match `~/Projects/alpine-fleet`. Edit the repo, preview, apply, check, commit.
Paths below are inside `hosts/pocketbrain/`. What the laptop should have too goes at the same path in `common/`
instead, never in both. `hosts/zmeu/` is the laptop: leave it alone unless Alex asks.

1. `pocketbrain-status`. If there is already drift or uncommitted work, tell Alex before adding to it.
2. Read `AGENTS.md` and `README.md` there, and `git log -- PATH` for why a file is as it is.
3. Edit:

   | What | Where |
   |---|---|
   | a package | `world`, under a comment that groups it |
   | a service | `services`, as `<runlevel> <service>` |
   | a system file | `rootfs/PATH`, for `/PATH`; owned by root |
   | one of Alex's files | `home/PATH`, for `/home/alex/PATH`; owned by alex; never secrets |
   | a command | `rootfs/usr/local/bin/NAME`, `chmod 755` |
   | a cron job | `rootfs/etc/crontabs/alex` |

   `world` and `services`, added to those in `common/`, are complete lists: what is not in them is **removed or stopped** by apply.
4. `make plan` shows the exact differences and changes nothing. Read all of it. A line you did not expect is someone
   else's change: stop and ask.
5. Show Alex the plan and get his yes, then `make apply`. It refuses changes that would lock out SSH. Don't work around
   a refusal.
6. Check that the thing itself works, then `make plan` (it should say "In sync") and `pocketbrain-status`.
   After an SSH or firewall change, ask Alex to try a second login before he closes this one.
7. `git add` the files you changed and commit with `area: what and why`. Push when he says so.

Apply restarts or reloads only sshd, sysctl, cron and the firewall. Restart anything else yourself
(`pocketbrain-services`). tmux: `tmux source-file /etc/tmux.conf`.

Removing a file from `rootfs/` or `home/` leaves it on the host: delete it there too. Files that apply replaced are in
`/var/backups/pocketbrain/`. To undo a change, `git revert` it and apply again.

To try something first, do it by hand, then either put it in the repo or undo it before you finish.
