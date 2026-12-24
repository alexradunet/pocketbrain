---
name: pocketbrain-services
description: Inspect, start, stop, add or schedule services and cron jobs on pocketbrain, which uses OpenRC, not
  systemd. Use for anything about daemons, boot, background jobs or timers.
---
# Services on pocketbrain (OpenRC)

There is no `systemctl` and no `journalctl`.

| To | Run |
|---|---|
| see everything | `rc-status -a`; crashed only: `rc-status --crashed` (exit status 1 means none) |
| check one | `rc-service NAME status` |
| start, stop, restart, reload | `doas -n rc-service NAME restart` |
| see what starts at boot | `rc-update show` |
| read its script and settings | `/etc/init.d/NAME`, `/etc/conf.d/NAME` |
| read its log | `grep NAME /var/log/messages`, or a file of its own in `/var/log` |

Starting or stopping by hand lasts until the next boot or `make apply`. For good: add or remove
`<runlevel> <service>` in `hosts/pocketbrain/services` and apply (`pocketbrain-change`). Normal daemons go in `default`.

- Test a config before a restart (`doas -n sshd -t`), and check the status after it.
- Ask before touching `sshd`, `nftables` or `networking`: they are how Alex gets in.
- A service that listens on the network also needs a firewall rule in `hosts/pocketbrain/rootfs/etc/nftables.nft`. Only port 22 is open.
  Bind to `127.0.0.1` unless it must be reached from outside, and ask before opening a port.

## A new daemon

If the package has a `NAME-openrc`, use that. Otherwise write `hosts/pocketbrain/rootfs/etc/init.d/NAME`, `chmod 755`:

```sh
#!/sbin/openrc-run
command=/usr/local/bin/NAME
command_user=alex
supervisor=supervise-daemon
depend() { need net; }
```

`supervise-daemon` starts it again when it dies.

## Scheduled jobs

Alex's jobs are in `hosts/pocketbrain/rootfs/etc/crontabs/alex` (min hour day month weekday command); apply restarts cron. Cron runs
with a bare environment: no `~/.profile`, so no API key and no `~/.local/bin` on `PATH`. Use full paths. A job
missed while the machine was off is not made up. Send its output to `logger -t NAME`, or it is lost.
