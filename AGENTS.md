# pocketbrain target rule

**pocketbrain is this OVHcloud VPS itself.** Unless the user explicitly names another target, OS updates, host configuration changes, and "rebuild" requests refer to this running Alpine Linux host—not a nested QEMU VM or a reusable VM image.

Work from this repository, `/home/alex/Projects/pocketbrain`:

- `make plan` — validate and preview changes without modifying the host.
- `make apply` — apply the Git-managed configuration idempotently.
- `make status` — inspect managed files, services, SSH, and firewall.
- `make check` — run non-modifying static checks.

The desired state is `world` (packages), `services` (OpenRC runlevels), `rootfs/` (system files), and `home/` (files owned by `alex` in `/home/alex`). Both lists are exact: anything unlisted is removed or disabled on apply. Change the host by editing these files, not with ad hoc `apk add`, `rc-update`, or edits in `/etc`.

The administrator is `alex`; use non-interactive `doas -n` for privileged commands. Before OS upgrades, rebuilds, firewall changes, or reboots, inspect the current state and preserve working key-based SSH access for `alex`. Obtain explicit confirmation before a full OS upgrade or reboot unless that operation was clearly requested. Never silently create a replacement VM instead of updating pocketbrain.
