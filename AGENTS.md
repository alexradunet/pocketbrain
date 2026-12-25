# debian-fleet: which machine you are changing

This repository configures every machine Alex runs, all on Debian 13:

- **server**: headless, reached over SSH (an OVHcloud VPS).
- **laptop**: Sway on its own hardware.
- **droid**: Debian in Termux on Alex's Android tablet, through `proot-distro`: the command line only, no Sway, no
  systemd.

`/etc/fleet.conf` says which one you are on (`HOST=`). `make` acts only on the machine it runs on. Unless Alex names
another target, "update", "rebuild" and configuration requests mean that machine itself, not a VM or an image. Never
apply one machine's configuration to another.

If `/etc/os-release` says Alpine, the machine has not been moved to Debian yet. Its configuration is the last Alpine
commit, `6deec59`; nothing here applies to it, and `apply.sh` refuses.

Work from this repository:

- `make diff` — what the edits here change on every host, against `origin/main`; needs no root.
- `make try HOST=laptop` — push the current commit to `try-laptop`, which only that host applies, as root, within
  15 minutes; `make try-end HOST=laptop` takes it back. Like a push to `main`, only when Alex asks.
- `make plan` — validate and preview changes without modifying the machine.
- `make apply` — apply the Git-managed configuration idempotently.
- `make status` — the machine at a glance: services, errors, updates, drift.
- `make doctor` — whether the machine is set up as designed: SSH keys, logins, GitHub, vault (`fleet-doctor`).
- `make check` — run non-modifying static checks.

**A push to `main` changes every machine it touches**, without anyone looking: `fleet-pull` applies it as root within
15 minutes. Push only what has been applied and works on the machine it was made on.

The desired state of a machine is `common/`, plus the `modules/` that the file `fleet` gives it, plus `hosts/HOST/`.
Each has `packages`, `services` (systemd units), `required` (what apply must never do without; do not shorten it to get
past a refusal), `rootfs/` (system files) and `home/` (the user's files). A
module is one feature, whole. A file is in one of them, never in two. A
change in `common/` or `modules/` reaches several machines. Change a machine by editing these files, not with ad hoc
`apt install`, `systemctl enable`, or edits in `/etc`: packages asked for by hand are removed on apply.

Never hardcode the user or their group: `FLEET_USER` may differ. In `services`, `%u` is the user. `common/` reaches droid,
where proot has no systemd and only pretends to be root: units and `services` go in the `systemd/` part of a module, which has the
same shape and which droid does not get. A scheduled job for droid goes in its `fleet-timers`.

Use non-interactive `sudo -n` for privileged commands; on laptop it needs Alex's password, so ask Alex to run
them. Before OS upgrades, rebuilds, firewall changes, or reboots, inspect the current state and preserve working
key-based SSH access. Obtain explicit confirmation before a full OS upgrade or reboot unless that operation was clearly
requested.
