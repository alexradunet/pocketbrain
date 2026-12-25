# The laptop (`HOST=laptop`)

What the `fleet*` skills do not say, because it holds only here. Managed by fleet: edit it in the repo, at
`modules/workstation/home/Vault/skills/fleet/machine.md`.

Alex's own computer: Debian 13 (glibc, systemd, apt) with Sway, the screen in front of Alex. Nobody logs in to it over
SSH: there is no SSH server, and it connects out to the server.

## Root

**You cannot use root here.** `sudo` asks for Alex's password, and you must never ask for it or handle it. `sudo -n`
fails, and that is expected. Where a skill writes `sudo COMMAND`, and for `make plan` and `make apply`, say exactly what
to run and why, and ask Alex to run it in a pane (`fleet-panes` can put the command there without Enter). Then read the
result (`pane read 200`). Without root you can still see most things.

`fleet-status` cannot check drift without root, so here it says "not checked": ask Alex for `make plan` when drift
matters.

## Ask Alex first, here

- Anything that touches the firewall, the network, `sudo` or the group `sudo`, or `~/.ssh`.

## Secrets, here

`/etc/wireguard`, and browser profiles.

## Only here

Tools: `foot` (the terminal), `nmcli` (Wi-Fi), `bluetoothctl`, `wpctl` (sound), `brightnessctl`, `grim` and `slurp`
(screenshots).

## A change (`fleet-change`)

- Nearly everything of the laptop's is in `modules/workstation/` and `modules/sway/`; `hosts/laptop/` has the touchpad
  and the lid. It also gets `common/`, the modules under `all` in the file `fleet`, and `modules/machine/`.
- Apply restarts or reloads only sysctl, systemd's units and timers, and the firewall. Anything else needs a restart:
  user services and Sway's own programs you can restart yourself; system services Alex does with sudo. Sway:
  `swaymsg reload`.

## Diagnose (`fleet-diagnose`)

Alex is in no log group, so only your own journal (`journalctl --user`) is readable without root.

- **Wi-Fi or network**: `nmcli device`, `nmcli connection show --active`
- **Bluetooth**: `bluetoothctl show`, `bluetoothctl devices Connected`, `nmcli radio` (is it switched off?)
- **sound**: `wpctl status` (which sink is the default, is it muted?), `systemctl --user status pipewire wireplumber`
- **screen, Sway**: `swaymsg -t get_outputs`, `swaymsg -t get_inputs`; Sway's own errors are in `journalctl --user` and
  `~/.sway.log`
- **hot, battery**: `cat /sys/class/power_supply/BAT*/capacity`

## Packages (`fleet-packages`)

- Before an update, also name `linux-image-*` (the kernel), firmware, `mesa`, `sway` and `pipewire`. A firmware update
  wants a reboot too.
- Debian's security updates install themselves daily, on mains power (`unattended-upgrades`); the rest waits for Alex's
  `sudo apt full-upgrade`. apt's own timer refreshes the package index, so `apt list --upgradable` is at most a day old.

## Services (`fleet-services`)

- There are two systemds: the system's, which needs root to change, and yours (`--user`: pipewire, wireplumber and the
  like), which you can run freely: `systemctl --user --failed`, `systemctl --user restart NAME`.
- Ask before touching `nftables`, `NetworkManager` or `bluetooth`.
- The firewall is `modules/workstation/rootfs/etc/nftables.conf`. Nothing is let in but answers, DHCP and mDNS.
- The machine is often off or asleep at night: keep `Persistent=true` in a timer.
