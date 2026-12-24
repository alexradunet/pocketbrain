---
name: fleet-services
description: Inspect, start, stop, add or schedule services and timers on this laptop or desktop, with systemd. Use for
  anything about daemons, boot, background jobs or scheduled jobs.
---
# Services on this machine (systemd)

There are two systemds: the system's, which needs root to change, and yours (`--user`: pipewire, wireplumber and the
like), which you can run freely.

| To | Run |
|---|---|
| see what failed | `systemctl --failed`, `systemctl --user --failed` |
| see everything running | `systemctl list-units --type=service --state=running` |
| check one | `systemctl status NAME` |
| restart one of yours | `systemctl --user restart NAME` |
| restart a system one | Alex: `sudo systemctl restart NAME` |
| see what starts at boot | `systemctl list-unit-files --state=enabled` |
| read its definition | `systemctl cat NAME` |
| see scheduled jobs | `systemctl list-timers` |

Starting or stopping by hand lasts until the next boot or `make apply`. For good: add or remove the unit's full name in
the right `services` file and have Alex apply (`fleet-change`). Debian turns on many services when their package is
installed; those need no line, and go with the package.

- Ask before touching `ssh`, `nftables`, `NetworkManager` or `bluetooth`.
- A service that listens on the network also needs a firewall rule in `layers/workstation/rootfs/etc/nftables.conf`, and
  that reaches both machines. Bind to `127.0.0.1` unless it must be reached from outside, and ask before opening a port.

## Scheduled jobs

Copy the pair `barec-update@.service` and `barec-update@.timer` from `layers/machine/rootfs/etc/systemd/system/`: a
service that runs once, and a timer that says when (`OnCalendar`; check it with `systemd-analyze calendar
'*-*-* 04:30'`). List `NAME@%u.timer` in `services`. Jobs run with a bare environment: no `~/.profile`, so no API key
and no `~/.local/bin` on `PATH`. Use full paths. The machine is often off or asleep at night: keep `Persistent=true`, so
a missed run is made up, and let the job cope with no network yet. Their output is in the journal.
