---
name: fleet-services
description: Inspect, start, stop, add or schedule services and timers on this server, with systemd. Use for anything
  about daemons, boot, background jobs or scheduled jobs.
---
# Services on the server (systemd)

| To | Run |
|---|---|
| see what failed | `systemctl --failed` |
| see everything running | `systemctl list-units --type=service --state=running` |
| check one | `systemctl status NAME` |
| start, stop, restart, reload | `sudo -n systemctl restart NAME` |
| see what starts at boot | `systemctl list-unit-files --state=enabled` |
| read its definition | `systemctl cat NAME` |
| read its log | `sudo -n journalctl -u NAME -n 50 --no-pager` |
| see scheduled jobs | `systemctl list-timers` |

Starting or stopping by hand lasts until the next boot or `make apply`. For good: add or remove the unit's full name in
`hosts/server/services` and apply (`fleet-change`). Debian turns on many services when their package is installed; those
need no line, and go with the package.

- Test a config before a restart (`sudo -n sshd -t`), and check the status after it.
- Ask before touching `ssh`, `nftables` or the network: they are how Alex gets in.
- A service that listens on the network also needs a firewall rule in `hosts/server/rootfs/etc/nftables.conf`. Only port
  22 is open. Bind to `127.0.0.1` unless it must be reached from outside, and ask before opening a port.

## A new daemon

If the package brings a unit, use that. To change it, put a drop-in at `rootfs/etc/systemd/system/NAME.service.d/fleet.conf`.
Otherwise write `hosts/server/rootfs/etc/systemd/system/NAME.service`:

```ini
[Unit]
Description=What it does
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=/usr/local/bin/NAME
User=alex
Restart=on-failure

[Install]
WantedBy=multi-user.target
```

## Scheduled jobs

Copy the pair `barec-update@.service` and `barec-update@.timer`: a service that runs once, and a timer that says when
(`OnCalendar`; check it with `systemd-analyze calendar '*-*-* 04:30'`). List `NAME@%u.timer` in `services`. Jobs run with a
bare environment: no `~/.profile`, so no API key and no `~/.local/bin` on `PATH`. Use full paths. With `Persistent=true` a
job missed while the machine was off is made up. Their output is in the journal.
