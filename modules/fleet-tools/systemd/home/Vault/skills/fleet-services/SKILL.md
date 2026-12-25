---
name: fleet-services
description: Inspect, start, stop, add or schedule services and timers on this machine, with systemd. Use for anything
  about daemons, boot, background jobs or scheduled jobs.
---
# Services on this machine (systemd)

A command written with `sudo` needs root: `~/Vault/skills/fleet/machine.md` says who runs it here, which services to
ask about first, and where this machine's firewall is.

| To | Run |
|---|---|
| see what failed | `systemctl --failed` |
| see everything running | `systemctl list-units --type=service --state=running` |
| check one | `systemctl status NAME` |
| start, stop, restart, reload | `sudo systemctl restart NAME` |
| see what starts at boot | `systemctl list-unit-files --state=enabled` |
| read its definition | `systemctl cat NAME` |
| read its log | `sudo journalctl -u NAME -n 50 --no-pager` |
| see scheduled jobs | `systemctl list-timers` |

Starting or stopping by hand lasts until the next boot or `make apply`. For good: add or remove the unit's full name in
the right `services` file and apply (`fleet-change` says which). Debian turns on many services when their package is
installed; those need no line, and go with the package.

- Test a config before a restart, where the program can, and check the status after it.
- A service that listens on the network also needs a firewall rule. Bind to `127.0.0.1` unless it must be reached from
  outside, and ask before opening a port.

## A new daemon

If the package brings a unit, use that. To change it, put a drop-in at `rootfs/etc/systemd/system/NAME.service.d/fleet.conf`.
Otherwise write `rootfs/etc/systemd/system/NAME@.service`, and list `NAME@%u.service` in `services`: the user's name
comes from there, never from the file.

```ini
[Unit]
Description=What it does, for %i
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/NAME
User=%i
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

## Scheduled jobs

Copy the pair `barec-update@.service` and `barec-update@.timer` from `modules/barec/systemd/rootfs/etc/systemd/system/`: a
service that runs once, and a timer that says when (`OnCalendar`; check it with `systemd-analyze calendar
'*-*-* 04:30'`). List `NAME@%u.timer` in `services`. Jobs run with a bare environment: no `~/.profile`, so no API key
and no `~/.local/bin` on `PATH`. Use full paths. With `Persistent=true` a job missed while the machine was off or asleep
is made up; let the job cope with no network yet. Their output is in the journal.
