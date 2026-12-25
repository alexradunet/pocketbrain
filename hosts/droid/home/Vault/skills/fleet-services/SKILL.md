---
name: fleet-services
description: Inspect, run, add or change background and scheduled jobs on droid, the tablet, which has no systemd. Use for
  anything about daemons, background jobs or scheduled jobs.
---
# Background jobs on droid (no systemd)

There is no systemd in proot: no `systemctl`, `journalctl` or units. Timers and services that the repo has under
`modules/machine` are for the other machines.

## Scheduled jobs

`fleet-timers` runs them while a session is open: `vault-sync` every 5 minutes, `fleet-pull` every 15, `barec-update` daily from 04:30 and
`fleet-check` daily from 09:00. A daily job missed while Termux was closed runs at the next login. `/etc/profile.d/droid.sh`
starts one per login session; one works, the others wait to take over.

| To | Run |
|---|---|
| see whether it runs | `fleet-status`, or `pgrep -af fleet-timers` |
| read what the jobs said | `tail -50 ~/.local/state/fleet/timers.log` |
| run a job now | its name, such as `vault-sync` |
| have a daily job run again today | delete `~/.local/state/fleet/NAME.day` |

To add one, put the command in `rootfs/usr/local/bin/NAME` and a line `daily HHMM NAME` in
`rootfs/usr/local/bin/fleet-timers`, both under `hosts/droid/`, and apply (`fleet-change`). It takes effect at the next
login. Jobs run as the user, with the login's environment but no terminal. They run one after the other, so a job must end.

## A daemon

Run it in a tmux window or session of its own; it ends with the login session that tmux was started in. Bind it to
`127.0.0.1`: Android's other apps can reach that, and the network could reach any other address. Ports below 1024 are not
available. If something must always run, it belongs on the server: propose that.
