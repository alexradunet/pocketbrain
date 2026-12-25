# The server (`HOST=server`)

What the `fleet*` skills do not say, because it holds only here. Managed by fleet: edit it in the repo, at
`hosts/server/home/Vault/skills/fleet/machine.md`.

Alex's OVHcloud VPS: Debian 13 (glibc, systemd, apt), reached over SSH, in tmux. No GUI. It is the hub of the fleet:
the other machines log in here, sync `~/Vault` through `~/Vault.git` here, and take barec's settings from here.

## Root

Root is `sudo -n COMMAND`, without a password, and logged in the journal. Where a skill writes `sudo COMMAND`, you run
it as `sudo -n COMMAND`. `make plan` and `make apply` you run yourself.

## Ask Alex first, here

- Anything that could cut off SSH: sshd, the firewall, the network, `sudo`, `authorized_keys`, the group `sudo`.
  SSH is the normal way in. If it breaks, only OVHcloud's console is left.

## Secrets, here

`/etc/wireguard`.

## Only here

- **`fleet-hosts`** shows which commit each machine of the fleet has applied, and when it was last heard from.
- `~/Projects/barec` is barec's own source; the barec you run is still the release in `~/.local/bin`.

## A change (`fleet-change`)

- This machine's own files are in `hosts/server/`; it also gets `common/`, the modules under `all` in the
  file `fleet`, and `modules/machine/`.
- Apply refuses changes that would lock out SSH. After an SSH or firewall change, ask Alex to try a second login
  before closing this one.
- Apply restarts or reloads only sshd, sysctl, systemd's units and timers, and the firewall. Restart anything else
  yourself (`fleet-services`).
- To try something first, do it by hand, then either put it in the repo or undo it before you finish.

## Diagnose (`fleet-diagnose`)

- **login**: `sudo -n journalctl -u ssh -n 30 --no-pager`, `sudo -n sshd -t`
- Normal here, not worth reporting: hundreds of refused SSH logins a day from bots (only Alex's keys work).

## Packages (`fleet-packages`)

- Its own list is `hosts/server/packages`.
- Before an update, also name `linux-image-*` (the kernel), `openssh-server` and `openssl`.
- SSH after an update, if needed: `sudo -n sshd -t && sudo -n systemctl restart ssh`.
- Debian's security updates install themselves daily (`unattended-upgrades`); the rest waits for `apt full-upgrade`.

## Services (`fleet-services`)

- Its own list is `hosts/server/services`.
- Ask before touching `ssh`, `nftables` or the network: they are how Alex gets in. Test sshd's config before a
  restart: `sudo -n sshd -t`.
- The firewall is `hosts/server/rootfs/etc/nftables.conf`. Only port 22 is open.
