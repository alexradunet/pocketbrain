---
name: fleet-services
description: Inspect, start, stop, add or schedule services and timers on droid, the tablet, with systemd. Use for
  anything about daemons, boot, background jobs or scheduled jobs.
---
# Services on droid (systemd)

| To | Run |
|---|---|
| see what failed | `systemctl --failed`, `systemctl --user --failed` |
| see everything running | `systemctl list-units --type=service --state=running` |
| check one | `systemctl status NAME` |
| start, stop, restart, reload | `sudo -n systemctl restart NAME` |
| see what starts at boot | `systemctl list-unit-files --state=enabled` |
| read its definition | `systemctl cat NAME` |
| read its log | `sudo -n journalctl -u NAME -n 50 --no-pager` |
| see scheduled jobs | `systemctl list-timers` |

**Never stop, disable or change Android's own services** (`ttyd`, `forwarder-guest`, `weston`, and the others that came
with the image): the Terminal app needs them.

Starting or stopping by hand lasts until the next boot or `make apply`. For good: add or remove the unit's full name in
`hosts/droid/services` and apply (`fleet-change`). Debian turns on many services when their package is installed; those
need no line, and go with the package.

Nothing from outside reaches this machine, so a daemon here serves only the tablet. Bind it to `127.0.0.1`.

## A new daemon

If the package brings a unit, use that. To change it, put a drop-in at `rootfs/etc/systemd/system/NAME.service.d/fleet.conf`.
Otherwise write `hosts/droid/rootfs/etc/systemd/system/NAME@.service`, started as `NAME@%u.service` in `services`, so
that the user's name is not in the file:

```ini
[Unit]
Description=What it does, for %i

[Service]
ExecStart=/usr/local/bin/NAME
User=%i
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

## Scheduled jobs

Copy the pair `barec-update@.service` and `barec-update@.timer`: a service that runs once, and a timer that says when
(`OnCalendar`; check it with `systemd-analyze calendar '*-*-* 04:30'`). List `NAME@%u.timer` in `services`. Jobs run with a
bare environment: no `~/.profile`, so no API key and no `~/.local/bin` on `PATH`. Use full paths. The machine runs only
while the Terminal app does: use `Persistent=true`, so that a job missed meanwhile is made up. Their output is in the
journal.
