# alpine-fleet

The declarative configuration of Alex's own fleet of Alpine 3.25 machines, administered as `alex` with `doas`:

- **balaur**: this OVHcloud VPS. It is not a nested VM or an image; see `AGENTS.md`.
- **zmeu**: the laptop: the same tools, with Sway and LibreWolf.

## The desired state is data

A machine gets `common/` plus `hosts/<its hostname>/`. Both have the same shape:

| Edit | Controls | Alpine equivalent |
| --- | --- | --- |
| `world` | which packages are requested | `/etc/apk/world` |
| `services` | which services run, per runlevel | `/etc/runlevels` |
| `rootfs/` | files and symlinks, at their real paths | `/` |
| `home/` | user files, owned by `alex` | `/home/alex` |

The two lists are added together, and the result is exact. A file lives in `common/` or under
the host, never both: there are no overrides, and apply refuses duplicates. Each host also has
`required`, the packages and services that apply refuses to do without.

`scripts/merge.sh` combines the two and `scripts/apply.sh` makes the host match, using plain
`apk`, OpenRC and `nft`. Paths below are inside `common/` or `hosts/<hostname>/`.

## Use

```sh
make plan              # show drift, with file diffs; changes nothing
make apply             # fix drift, then verify there is none left
make status            # plan + service states + active firewall
make check             # shell syntax, and that every machine merges
balaur-status          # the whole machine at a glance: services, errors, updates, drift
make test-idempotence  # cause harmless drift on this host, prove it is repaired
```

- **Add or remove a package:** edit `world`. A package installed by hand with
  `apk add` is removed by the next `make apply` unless it is listed.
- **Add a service:** list its package in `world` and `<runlevel> <service>` in
  `services`. Removing the line stops and disables it.
- **Manage a user config:** put it under `home/`, at its path below `/home/alex`.
  Never put secrets there.
- **Manage another file:** put it under `rootfs/`. Files are root-owned, 0644
  (0755 if executable); exceptions go in `mode_of` in `scripts/apply.sh`.
  SSH, sysctl, hostname, cron and firewall changes take effect immediately. Restart
  other services yourself after changing their files.

Removing a file from `rootfs/` or `home/` stops managing it but does not delete it from the
host. Replaced files are saved in `/var/backups/balaur/`.

## Between panes

`pane` lists the tmux panes, `pane read` prints the one beside you, and `pane paste` types
stdin into it without Enter. It is for AI harnesses above all: barec and Claude Code learn it
from the `balaur-panes` skill, and any other can be told to run `pane --help`.

## tmux after a restart

`tmux-persist` saves the tmux sessions every 5 minutes, also while detached, and restores them when
tmux next starts. `Ctrl+b Ctrl+s` saves at once. Saves are in `~/.local/share/tmux/resurrect`, and
include command lines but not scrollback. Which programs start again is set in `/etc/tmux.conf`.
The work is done by a copy of [tmux-resurrect](https://github.com/tmux-plugins/tmux-resurrect) at
`cff343c`, in `common/rootfs/usr/local/share/`, with one fix: panes without a title (PR 583).

## The tmux session main

An SSH login to balaur lands in the tmux session `main`. `Ctrl+b s` picks another session, and
`Ctrl+b :new -s NAME` makes one. `Ctrl+b d` detaches and closes the connection; everything keeps
running. For a login without tmux: `ssh -t balaur sh`. It is set in `/etc/profile.d/tmux.sh`.

On zmeu, terminals open zmeu's own `main` (`foot.ini`); `foot sh` from Super+d opens one without tmux.
With balaur's tmux inside zmeu's, `Ctrl+b` controls zmeu's and `Ctrl+b Ctrl+b` balaur's.

## Inbox

`balaur-check` runs daily at 09:00, without AI. When `balaur-status` has something
new to say, it leaves a note, and tmux shows a yellow `inbox 1`. `inbox` reads the notes and
`inbox done` puts them away. It says each thing once, and never installs updates.

## barec

`Ctrl+b a` in tmux opens barec in a sidebar, working in `~/Vault` (`barec-sidebar`).
What barec knows about this machine is in `hosts/balaur/home/Vault/skills/`. Edit it here:
`make apply` copies it to `~/Vault/skills/`, where barec reads it.

`barec-update` installs the latest [barec](https://github.com/alexradunet/barec)
release into `~/.local/bin`, and cron runs it daily at 04:30 as `alex`. This is the
one thing not pinned here: publishing a release puts it on this host, where barec can
use `doas`. `barec-update --rollback` restores the previous version and skips the bad
one. Results are in `/var/log/messages`. Run development builds from their checkout
(`~/Projects/barec/build/barec`) instead of installing them.

## Claude Code

Both machines get `claude-code` from Anthropic's signed apk repository, `stable` channel, about
a week behind the newest release. It does not update itself: `doas apk upgrade -U` does. Its
signing key is in `common/rootfs/etc/apk/keys/`. Log in once per machine by running `claude`.

## Safety

Apply refuses to run if the result could lock you out: `alex` has no authorized
key, SSH or doas config is invalid, SSH no longer allows `alex` on port 22, the
firewall blocks port 22, or an essential package or service is unlisted. Keep
your session open and test a new login after SSH or firewall changes.

Apply never upgrades the system as a whole or reboots. To install updates within
the current release: `doas apk upgrade -U`.

## Rebuilding balaur from a fresh Alpine 3.25 VPS

1. Create `alex` in group `wheel`, with an SSH key in `authorized_keys`.
2. Install `doas` and `git`, and allow `permit nopass :wheel` in `/etc/doas.d/`.
3. Clone this repository to `/home/alex/Projects/alpine-fleet`.
4. Set the name that selects the configuration: `doas hostname balaur`.
5. Run `./scripts/apply.sh --check`, review it, then run `./scripts/apply.sh`.
6. As `alex`, run `barec-update` to install barec.

## Installing zmeu

This erases the laptop. Start from the Alpine 3.25 USB stick, log in as `root`, then:

1. `setup-interfaces -r`, to get online.
2. `setup-alpine -f https://raw.githubusercontent.com/alexradunet/alpine-fleet/main/hosts/zmeu/answers`.
   Create the user `alex`. The disk and its swap are encrypted. Restart without the stick.
3. As `root`: `wget -O install.sh https://raw.githubusercontent.com/alexradunet/alpine-fleet/main/hosts/zmeu/install.sh`
   and `sh install.sh`. It clones this repository, shows the plan, asks, applies, restarts.
4. Log in as `alex` on the first console: Sway starts. Join the Wi-Fi with `nmtui` in a terminal
   (Super+Return): NetworkManager has taken over.

SSH then takes keys only. Later changes go through `make plan` and `make apply`, as on balaur.
To replace the desktop itself, use a text console (Ctrl+Alt+F3), not a terminal inside it.

## Deliberately not managed

- Secrets: SSH host keys, `authorized_keys`, and WireGuard keys and tunnels.
- Machine-specific boot and network state created by the image: `/etc/fstab`,
  `/etc/network/interfaces` (except on zmeu), bootloader configuration.
- User accounts.
