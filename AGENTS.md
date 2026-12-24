# alpine-fleet: which machine you are changing

This repository, alpine-fleet, configures every machine Alex runs on Alpine. The server, balaur, was called pocketbrain until December 2026: its commands and skills (`pocketbrain-status`, ...) and the domain pocketbrain.eu still carry that name.

**balaur is this OVHcloud VPS itself.** Unless the user explicitly names another target, OS updates, host configuration changes, and "rebuild" requests refer to this running Alpine Linux host—not a nested QEMU VM or a reusable VM image.

The repository also holds `zmeu`, Alex's laptop (Alpine, Sway). It is a separate machine: `make` acts only on the machine it runs on, chosen by hostname. Never apply one machine's configuration to the other.

Work from this repository, `/home/alex/Projects/alpine-fleet`:

- `make plan` — validate and preview changes without modifying the host.
- `make apply` — apply the Git-managed configuration idempotently.
- `make status` — inspect managed files, services, SSH, and firewall.
- `make check` — run non-modifying static checks.

The desired state of a machine is `common/` plus `hosts/<hostname>/`. Each has `world` (packages), `services` (OpenRC runlevels), `rootfs/` (system files), and `home/` (files owned by `alex` in `/home/alex`). A file is in one of the two, never both. The merged lists are exact: anything unlisted is removed or disabled on apply. A change in `common/` reaches every machine. `hosts/<hostname>/required` names what apply must never remove; do not shorten it to get past a refusal. Change the host by editing these files, not with ad hoc `apk add`, `rc-update`, or edits in `/etc`.

The administrator is `alex`; use non-interactive `doas -n` for privileged commands. Before OS upgrades, rebuilds, firewall changes, or reboots, inspect the current state and preserve working key-based SSH access for `alex`. Obtain explicit confirmation before a full OS upgrade or reboot unless that operation was clearly requested. Never silently create a replacement VM instead of updating balaur.
