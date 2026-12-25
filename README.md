# debian-fleet

The declarative configuration of Alex's own machines, all on Debian 13 (trixie):

| Host | What it is | Screen |
| --- | --- | --- |
| `server` | a VPS or any other machine reached over SSH | none |
| `laptop` | a computer with a screen, a touchpad and a battery | Sway |
| `droid` | Debian in Termux on Android, through proot | none: Termux |

All have the same tools: tmux, Helix, git, barec, Claude Code and a few scripts.

## Install

On a fresh Debian 13, as a user who can use `sudo`, or as root without it:

```sh
curl -fsSLO https://raw.githubusercontent.com/alexradunet/debian-fleet/main/install.sh
sudo sh install.sh server      # or laptop; droid differs, see below
```

It creates the user, sets the hostname, clones this repository to `~/Projects/debian-fleet`, shows the plan, asks, and
applies it. Run it again whenever something went wrong halfway. For a second server, give it its own name:
`sudo sh install.sh server web2`. No `curl` yet? `apt install curl`, or use `wget`.

**server.** Order it with Debian 13 and your SSH key, and log in as the provider's user, usually `debian`. The installer
creates `alex`, with that user's SSH keys (or those in `FLEET_KEYS`, a file or URL): only a server needs keys to let in. Before you close that session, check that
`ssh alex@SERVER` works from another terminal. Then run `barec-update` as `alex`, or wait until 04:30.

**laptop.** This erases the computer. Install from the
[Debian 13 netinst](https://www.debian.org/distrib/netinst) USB stick (amd64):

1. Create the user `alex`. Leave root's password empty, so that `alex` gets `sudo`.
2. Choose *Guided - use entire disk and set up encrypted LVM*.
3. At *Software selection*, keep only *standard system utilities*: no desktop.
4. Restart, log in, and run the installer as above.
5. Restart, and log in as `alex` on the first console: it becomes Sway, and leaving Sway logs out. Join the Wi-Fi with `nmtui` in a terminal
   (Super+Return): NetworkManager has taken over.
6. Run `barec-update`, or wait until 04:30. barec's settings and API key come from the server with the vault (below).

**droid.** Debian in [Termux](https://termux.dev), through [proot-distro](https://github.com/termux/proot-distro). Install
Termux from [F-Droid](https://f-droid.org/en/packages/com.termux/), and in it:

```sh
pkg update && pkg install proot-distro
proot-distro install debian:trixie
proot-distro login debian --hostname droid
```

You are now root in Debian, without `sudo`:

```sh
apt update && apt install -y curl
curl -fsSLO https://raw.githubusercontent.com/alexradunet/debian-fleet/main/install.sh
sh install.sh droid
exit
```

Back in Termux, get the font that tmux's icons need, and a short way in:

```sh
mkdir -p ~/.termux && curl -fsSLo ~/.termux/font.ttf https://raw.githubusercontent.com/alexradunet/debian-fleet/main/modules/sway/rootfs/usr/local/share/fonts/jetbrains-mono-nerd/JetBrainsMonoNerdFont-Regular.ttf
termux-reload-settings
echo "alias droid='termux-wake-lock; proot-distro login debian --user alex --hostname droid'" >> ~/.bashrc
echo '[ "$SHLVL" = 1 ] && [ -z "$NO_DROID" ] && droid' >> ~/.bashrc
```

Open a new Termux session: it goes straight into droid as `alex`. `exit` drops back to Termux itself, where
`proot-distro login debian` (no `--user`) is root in Debian, for when `sudo` is broken. Always give the hostname: the vault and barec tell machines apart by it. Then
run `barec-update`; barec's settings and API key come from the server with the vault (below).

There is no Sway, browser, SSH server, firewall or systemd. `fleet-timers` runs the scheduled jobs instead, only while a
session is open; everything stops when the session that started it closes. `sudo` asks for no password: root is only
pretended, and Android's own lock is the lock. If programs die with `signal 9`, turn on *Disable child process
restrictions* in Android's Developer options.

Before this, droid lived in Android's own Terminal app. There is no conversion in place, and that one must not apply this
configuration: commit `049fca2` is the last for it. Take along what is not in here (the list is under
[From the Alpine machines](#from-the-alpine-machines)), then turn off *Linux development environment*, which erases it.

## A new or reinstalled machine

Its keys are made on it and never copied. After `install.sh`, with the server's address given
([The server's address](#the-servers-address)), run `fleet-enrol` on it. It makes the keys it lacks, prints one command
to run on the server, and waits. On the server, that command shows who would get in and who would no longer, and asks.
Then the machine joins the vault, which brings barec's settings and API key, and shows the key to add on GitHub.
`fleet-doctor` says what is still missing.

You need a machine that can still log in to the server: enrol the new one before you lose the last. Of the two keys in
the command, `--vault` may only sync `~/Vault`; `--login` may do everything there, so leave it off for a machine that should not
log in. A reinstalled machine of the same name replaces its old keys. One that is gone: `fleet-enrol --remove NAME` on
the server, and delete its key on GitHub.

The server itself is not enrolled: its login keys come from `install.sh`, its deploy keys from
[Pushing to GitHub](#pushing-to-github).

## The desired state is data

The file `fleet` lists every machine and the modules it uses. A module is a directory in `modules/` with all that one
feature needs: its packages, files and services. Naming it turns it on; there is no other switch.

```
all
  use tmux ...

host laptop
  use machine sway workstation
```

Each machine gets `common/`, the modules under `all` and its own name, and `hosts/HOST/` if there is one. A module does not
bring others along, so `fleet` shows all there is. A new machine is a `host` line, and a `hosts/HOST/` for what only it has.

Each of these directories has the same shape, and every part is optional:

| Edit | Controls |
| --- | --- |
| `packages` | which packages are asked for |
| `unwanted` | which packages the image came with may go all the same |
| `services` | which systemd units are on; `%u` is the user. None on droid |
| `required` | what apply refuses to do without |
| `rootfs/` | files and symlinks, at their real paths |
| `home/` | the user's files, below their home directory |
| `systemd/` | all of the above once more, left out where `fleet` says `systemd no` (droid) |

The lists are added together. A file lives in one place only: there are no overrides, and apply refuses duplicates, and names it does not know.
`/etc/fleet.conf`, written by the installer, says which host a machine is and who its user is.

`scripts/merge.sh` puts them together and `scripts/apply.sh` makes the machine match, using plain `apt`, systemd and
`nft`.

## Use

```sh
make diff              # what your edits change on every host, against origin/main (or BASE=COMMIT); no root
make try HOST=laptop   # try the current commit on one host only, before main; make try-end takes it back
make plan              # show drift, with file diffs; changes nothing
make apply             # fix drift, then verify there is none left
make status            # the machine at a glance: services, errors, updates, drift (fleet-status)
make doctor            # is it set up as designed: SSH keys, logins, GitHub, vault (fleet-doctor)
make check             # shell syntax, and that every host merges
make test-idempotence  # cause harmless drift on this machine, prove it is repaired
```

- **Add or remove a package:** edit `packages`. One installed by hand with `apt install` is removed by the next
  `make apply` unless it is listed. What came with the image or the Debian installer (kernel, bootloader)
  stays, unless a host lists it in `unwanted`: `/var/lib/fleet/baseline` lists it. Recommended packages are not installed: list those you want.
- **Add a service:** list its package, and its unit in `services`. Removing the line stops and disables it. Debian also
  turns on many services just by installing them; those go with their package.
- **Manage a user config:** put it under `home/`. Never put secrets there.
- **Manage another file:** put it under `rootfs/`. Files are root-owned, 0644 (0755 if executable); exceptions go in
  `mode_of` in `scripts/apply.sh`. SSH, sysctl, systemd units, timers and the firewall take effect immediately. Restart other
  services yourself after changing their files.

**Generated user state:** an executable under `rootfs/usr/local/lib/fleet/apply.d/` is a user-state hook. After packages
and files are synced, apply runs it as the user with `check`, then with `apply` if the read-only check finds drift. The
verification pass must succeed afterwards. Hooks never run as root; droid uses one to fetch and build its pinned Helix C
grammar without downloading anything during `make plan`.

Removing a file from `rootfs/` or `home/` deletes it from the machine at the next `make apply` (`/var/lib/fleet/files`
lists what fleet installed), except a file a Debian package also ships, such as `/etc/nftables.conf`: that one stays as it
is. Empty folders stay. Replaced and deleted files are saved in `/var/backups/fleet/`, for 90 days.

## Between panes

`pane` lists the tmux panes, `pane read` prints the one beside you, and `pane paste` types
stdin into it without Enter. It is for AI harnesses above all: barec and Claude Code learn it
from the `fleet-panes` skill, and any other can be told to run `pane --help`.

## tmux

tmux does not start by itself: run `tmux new -A -s main` to open or rejoin `main`. `Ctrl+b s` picks
another session, and `Ctrl+b :new -s NAME` makes one. `Ctrl+b d` detaches; everything keeps running.
With the server's tmux inside a local one, `Ctrl+b` controls the outer one and `Ctrl+b Ctrl+b` the
server's.

`tmux-persist` saves the sessions every 5 minutes, also while detached, and restores them when
tmux next starts. `Ctrl+b Ctrl+s` saves at once. Saves are in `~/.local/share/tmux/resurrect`, and
include command lines but not scrollback. Which programs start again is set in `/etc/tmux.conf`.
The work is done by a copy of [tmux-resurrect](https://github.com/tmux-plugins/tmux-resurrect) at
`cff343c`, in `modules/tmux/rootfs/usr/local/share/`, with one fix: panes without a title (PR 583).

## Updating the fleet

Change a machine, `make apply` there, commit and push: the others follow by themselves. Every 15 minutes `fleet-pull`
fetches `main` from GitHub and applies it if it changes that machine; one that was off catches up. `sudo fleet-pull`
does it now. It installs what the repo lists, but never upgrades Debian or reboots.

It applies nothing, and says so in the inbox, when:

- the machine differs from the commit applied last, and matches no newer one either, because somebody is trying
  something there;
- the change touches SSH, the firewall, sudo or the network, which could lock you out;
- the plan fails, `main` was rewritten, or the machine has never matched the repo (a new one).

Look with `make plan`, then `make apply`; after that it goes on by itself. An apply that fails halfway is tried again.

It runs as root from its own clone, `/var/lib/fleet/repo.git`, never from `~/Projects/debian-fleet`, which any program
of yours could change. It does move that checkout along when it is on `main` and clean. What it did is in
`journalctl -u fleet-pull`, on droid in `~/.local/state/fleet/timers.log`. To pause it until the next boot or `make apply`:
`sudo systemctl stop fleet-pull.timer`.

`fleet-hosts` on the server, or `ssh server fleet-hosts`, shows which commit each machine has applied, why one is on hold,
and when it was last heard from. Each says so with every vault-sync, through its vault key; only the last report is
kept, in `~/.local/state/fleet/hosts/`. A machine that is off is silent, not broken.

**Whoever can push to `main`, or a `try-` branch, is root on every machine**, the laptop included: the account's keys, and the server's
deploy key. Commits are not checked for a signature, and holding back SSH and firewall changes is against accidents,
not against an attacker.

### Trying a commit on one machine

`make diff` shows, from any machine, what your edits change on each host: packages, services and files, not drift. To
try it for real before the others get it, commit without pushing and run `make try HOST=laptop`. That pushes the commit
to the branch `try-laptop`, which only the laptop's `fleet-pull` follows. `HOST` is the one in `/etc/fleet.conf`.

- Keep it: `git push origin HEAD:main`. The laptop is then on `main` again, and the others follow.
- Change it: commit again, or amend, and `make try` again.
- Drop it: `make try-end HOST=laptop`. The laptop goes back to `main`: packages, services and managed files, not data.
- Anything else pushed to `main` ends the trial too: `git pull --rebase`, and `make try` again.

A trial is a real apply, with the same holds as above. Meanwhile `fleet-status` there says it is on trial; `make apply`
there from `main` would undo it. The branch stays on GitHub until `make try-end`, harmless once it is in `main`.

## Inbox

On every machine, `fleet-check` runs daily at 09:00, without AI. When `fleet-status` has something
new to say, it leaves a note, and tmux shows a yellow `inbox 1`. `inbox` reads the notes and
`inbox done` puts them away. It says each thing once, and never installs updates.

Every hour the server's `fleet-announce` fetches this repository from GitHub (fetch only: its checkout is left alone)
and writes, for each host, the newest commits that change it to `~/Vault/.fleet/HOST`: those in `common/`, `scripts/`,
the modules it uses, `fleet` and `hosts/HOST/`. vault-sync carries that to every machine. There, `fleet-status` lists those
commits that the machine's checkout does not have yet, and `fleet-check` turns them into a note: `git pull`,
`make plan`, `make apply`. A machine hears nothing of a change that does not touch it. Since `fleet-pull` that is the
safety net: it speaks up when a machine falls behind.

## barec

On every machine, `Ctrl+b a` in tmux opens barec in a sidebar, working in `~/Vault`
(`barec-sidebar`). What barec knows about the machine is in the `fleet*` skills, each thing written once: what holds
everywhere in `modules/fleet-tools/home/Vault/skills/` (`fleet-panes` in `modules/tmux/`), what holds where there is systemd
in the `systemd/` part of `fleet-tools`, and what holds on one machine in its `fleet/machine.md`, under `hosts/server/`, `modules/workstation/` (the laptop) and
`hosts/droid/`. Edit it here: `make apply` copies it to `~/Vault/skills/`, where barec reads it.

`barec-update` installs the latest [barec](https://github.com/alexradunet/barec)
release into `~/.local/bin`, and a timer runs it daily at 04:30, or at the next boot if the machine was
off. This is the one thing not pinned here: publishing a release puts it on every machine. On the server
and droid barec can use `sudo`; on the laptop `sudo` needs Alex's password,
so barec asks Alex to run such commands. `barec-update --rollback` restores the previous version and skips the bad
one. Results are in `journalctl -t barec-update`, on droid in
`~/.local/state/fleet/timers.log`. Run development builds from their checkout
(`~/Projects/barec/build/barec`) instead of installing them.

barec is configured once, on the server, and the vault carries it to the others:

- **Settings.** Edit `~/.config/barec/config.json` on the server (model, server, effort: barec's `docs/config.md`).
  `barec-config`, which runs before and after every vault-sync, publishes it to `~/Vault/.barec/config.json` there and
  writes it into `~/.config/barec/config.json` on laptop and droid, within ten minutes. Only `projects`, the folders
  you told barec to trust, stays each machine's own. A change made on another machine is overwritten: make it on the server.
- **API key.** `config.json` names the variable (`api_key_env`), and `~/Vault/.barec/env/NAME` holds its value, such as
  `~/Vault/.barec/env/OPENROUTER_API_KEY`. Every login shell exports it (`/etc/profile.d/barec.sh`), so it is in no
  `~/.profile`. A new key: write that file on the server, then open barec again (`Ctrl+b a`, `/quit`).

The key is then in the vault's git history on every machine, for good: whoever reads one machine's `~/Vault` has it,
and replacing the file does not take the old key back. Revoke a key that leaked at its provider.

## Vault

`~/Vault` is the same on every machine: `vault-sync` keeps it in step through the git repository
`~/Vault.git` on the server. Every 5 minutes (`vault-sync@USER.timer`, or `fleet-timers` on droid), each machine commits what changed, takes in
what the others pushed, and pushes. barec writes its sessions to `Sessions/HOSTNAME/`, each machine to its own. What stays
out of git, such as fleet's skills, which differ by machine, is in `modules/vault-sync/rootfs/etc/vault-sync.gitignore`.

When two machines changed the same file between syncs, the sync stops and leaves a note in the inbox. Resolve it with
`cd ~/Vault && git pull --rebase`. The server refuses force-pushes and deletions, so history stays.
So does a server that could not be reached 12 times in a row, an hour of tries, such as when ssh cannot resolve its name.

To set it up, once on the server: `vault-sync serve`. Every other machine joins with `fleet-enrol`
([A new or reinstalled machine](#a-new-or-reinstalled-machine)). By hand that is `vault-sync key`, its line in the
server's `authorized_keys`, and `vault-sync join alex@server`. The line allows only fetch and push of `Vault.git`, and
the report for `fleet-hosts` (`vault-git-shell`), though the key logs in as alex.

vault-sync uses only that key, never the machine's usual one or the agent, and without it does not sync. Never put it on
GitHub, and never add it to the server without its `restrict,command=` prefix: either would make it a full login.

All the same, anything pushed to the vault is read by barec on every machine, the server included.

## The server's address

On laptop and droid, `ssh server` logs in to the server. The repository is public, so the address is not in it: it is in
`~/.ssh/config.d/server`, which only that machine has and `make apply` leaves alone. `FLEET_SERVER=ADDRESS sh install.sh
laptop` writes it; on a machine that has none yet:

```sh
mkdir -p -m 700 ~/.ssh/config.d
printf 'Host server\n    HostName ADDRESS\n    User %s\n' "$(id -un)" > ~/.ssh/config.d/server
```

Then `fleet-enrol` works too. A new address: change that one line on each machine.

## Pushing to GitHub

Fetching needs nothing: `debian-fleet` and `barec` are public, and the checkouts fetch over HTTPS. Pushing goes over SSH,
to the remote's pushurl. There is no `gh` and no token to expire.

**laptop and droid** push with the machine's own key, `~/.ssh/id_ed25519`, the one that logs in to the server. Once per
machine:

1. `fleet-enrol` made it. Add `~/.ssh/id_ed25519.pub` on GitHub under
   your account's Settings > SSH and GPG keys, titled after the machine.
2. `ssh -T git@github.com` says hello. The first time, check that GitHub's key is
   `SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU`.
3. In each checkout: `git remote set-url --push origin git@github.com:alexradunet/REPO.git` (`install.sh` already did
   it for `debian-fleet`).

**server** faces the internet, so it never holds a key of the account: it pushes with a deploy key per repository,
which reaches that one repository only. `hosts/server/home/.ssh/config.d/github` names them: `github-fleet` uses
`~/.ssh/github-debian-fleet`, `github-barec` uses `~/.ssh/github-barec`. For each:

1. `ssh-keygen -t ed25519 -N '' -C "server deploy key: REPO" -f ~/.ssh/github-REPO`
2. Add the `.pub` on GitHub in the repository's Settings > Deploy keys, with *Allow write access*.
3. `git remote set-url --push origin github-fleet:alexradunet/debian-fleet.git` (or `github-barec:alexradunet/barec.git`).

A machine that is gone: `fleet-enrol --remove NAME` on the server, and delete its key on GitHub.

## Claude Code

Every machine gets `claude-code` from Anthropic's signed apt repository, `stable` channel, about
a week behind the newest release. It does not update itself: `apt full-upgrade` does. Log in once per machine by
running `claude`.

## Safety

Only the server takes SSH logins: laptop and droid connect out to it, run no SSH server, and the laptop's firewall lets
nothing in on port 22. On the server, apply refuses to run if the result could lock you out: the user has no authorized key or is not in the
group `sudo`, the SSH or sudo config is invalid, SSH no longer takes keys on port 22, the firewall blocks port 22, or an
essential package or service is unlisted. Keep your session open and test a new login after SSH or firewall changes.

SSH takes keys only, from members of the group `sudo`. On a server that includes the provider's own user, such as
`debian`; once `alex` works, remove it and the sudo rule cloud-init gave it:
`sudo deluser --remove-home debian && sudo rm /etc/sudoers.d/90-cloud-init-users`. cloud-init makes no users after that. On the server, `sudo` asks for no password;
on the laptop it does.

Apply never upgrades the system as a whole or reboots. Debian's security updates install themselves daily on the server
and the laptop (`unattended-upgrades`; on the laptop only on mains power). Everything else: `sudo apt update && sudo apt full-upgrade`.

## From the Alpine machines

Up to commit `6deec59` this repository configured two Alpine machines, `balaur` (now `server`) and `zmeu` (now `laptop`).
There is no conversion in place: a machine moves by installing Debian on it. On a machine that is still Alpine, apply
refuses to run; use that commit there. Take along what is not in here: `~/.ssh`, `~/Vault`, `~/Projects`, `~/.profile`,
`~/.config/barec` and `/etc/wireguard`.

## Deliberately not managed

- Secrets: SSH host keys, `authorized_keys`, and WireGuard keys and tunnels.
- What the image or installer created: `/etc/fstab`, the server's network configuration, the bootloader.
- User accounts, after `install.sh` has made the one.
