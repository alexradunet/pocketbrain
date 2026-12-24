# debian-fleet: which machine you are changing

This repository configures every machine Alex runs, all on Debian 13:

- **server**: headless, reached over SSH (an OVHcloud VPS).
- **desktop** and **laptop**: Sway on their own hardware.
- **droid**: Debian in the Terminal app of Alex's Android tablet: the command line only, no Sway.

`/etc/fleet.conf` says which one you are on (`HOST=`). `make` acts only on the machine it runs on. Unless Alex names
another target, "update", "rebuild" and configuration requests mean that machine itself, not a VM or an image. Never
apply one machine's configuration to another.

If `/etc/os-release` says Alpine, the machine has not been moved to Debian yet. Its configuration is the last Alpine
commit, `6deec59`; nothing here applies to it, and `apply.sh` refuses.

Work from this repository:

- `make plan` — validate and preview changes without modifying the machine.
- `make apply` — apply the Git-managed configuration idempotently.
- `make status` — the machine at a glance: services, errors, updates, drift.
- `make check` — run non-modifying static checks.

The desired state of a machine is `common/`, plus the `layers/` that `hosts/HOST/includes` names, plus `hosts/HOST/`.
Each has `packages`, `services` (systemd units), `required` (what apply must never do without; do not shorten it to get
past a refusal), `rootfs/` (system files) and `home/` (the user's files). A file is in one of them, never in two. A
change in `common/` or `layers/` reaches several machines. Change a machine by editing these files, not with ad hoc
`apt install`, `systemctl enable`, or edits in `/etc`: packages asked for by hand are removed on apply.

Never hardcode the user or their group: on droid the user is `droid` and the group `users`. In `services`, `%u` is the
user. On droid, never remove or disable what came with the image (`ttyd`, `forwarder-guest`, `weston`, ...): the
Terminal app needs it.

Use non-interactive `sudo -n` for privileged commands; on desktop and laptop it needs Alex's password, so ask Alex to run
them. Before OS upgrades, rebuilds, firewall changes, or reboots, inspect the current state and preserve working
key-based SSH access. Obtain explicit confirmation before a full OS upgrade or reboot unless that operation was clearly
requested.
