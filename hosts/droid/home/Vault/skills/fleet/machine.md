# droid, the tablet (`HOST=droid`)

What the `fleet*` skills do not say, because it holds only here. Managed by fleet: edit it in the repo, at
`hosts/droid/home/Vault/skills/fleet/machine.md`.

Debian 13 (glibc, apt) in proot, inside the Termux app (`proot-distro`) on Alex's Android tablet, in tmux. No GUI. It
is not a virtual machine: proot only makes a folder of Termux look like a whole system. So:

- **There is no systemd**: no `systemctl`, no journal, no services. `fleet-timers` runs the scheduled jobs. The skills
  `fleet-services` and `fleet-diagnose` here are droid's own.
- Android owns the kernel, network, clock, sound and screen. There is no SSH server or firewall here.
- Everything ends when the session that started it closes, or when Android stops Termux.
- Termux's own files are visible under `/data/data/com.termux`, and perhaps Alex's under `/sdcard`: leave both alone
  unless Alex asks.
- On a tablet screen the sidebar is narrow: keep answers short.

## Root

Root is `sudo -n COMMAND`, without a password. Where a skill writes `sudo COMMAND`, you run it as `sudo -n COMMAND`;
`make plan` and `make apply` you run yourself. **Root is pretended.** It installs packages and edits `/etc`, but cannot
mount, use a firewall, or change the kernel or the network. As root every file looks like root's own: check owners as
yourself.

## Ask Alex first, here

- Anything that touches Termux's or Android's own files, `sudo` or the group `sudo`.
- Ending the session: that is this machine's reboot.

## A change (`fleet-change`)

- This machine's own files are in `hosts/droid/`; it also gets `common/` and the modules under `all` in the
  file `fleet`, without their `systemd/` parts.
- There is no `services` here. A scheduled job goes in `hosts/droid/rootfs/usr/local/bin/fleet-timers`
  (`fleet-services`).
- Apply restarts nothing here. `fleet-timers` and `/etc/profile.d` take effect at the next login.
- To try something first, do it by hand, then either put it in the repo or undo it before you finish.

## Packages (`fleet-packages`)

- Its own list is `hosts/droid/packages`. The tablet's disk is small.
- Never remove what came with the image. There is no screen here, so no graphical programs, and no systemd, so no
  packages that only bring a service.
- Before an update, also name the image's own packages. The kernel is Android's, not a package here: there is no kernel
  update, and a restart is logging out and in again from Termux. Termux's own packages (`pkg`) are Alex's to update,
  outside.
