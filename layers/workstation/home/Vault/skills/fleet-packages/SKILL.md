---
name: fleet-packages
description: Find, install, remove, explain or update software on this laptop or desktop with apt. Use when a command is
  missing, Alex wants a program, or updates, a new kernel or a reboot come up.
---
# Packages on this machine (apt)

First ask whether something installed already does the job. Alex counts every package as a cost.

## Look (no root needed)

- find: `apt search WORD`, `apt search --names-only WORD`; versions and where from: `apt policy NAME`
- what it is and needs: `apt show NAME`; its files: `dpkg -L NAME`; which package owns a file: `dpkg -S /path`
- why it is here: `apt-mark showmanual | grep -x NAME`, `apt-cache rdepends --installed NAME`
- what an install or removal would do: `apt-get -s install --no-install-recommends NAME`, `apt-get -s remove NAME`

## Install and remove

Add or delete the line in the right `packages` file (`fleet-change` says which) and have Alex apply. A package from a
plain `apt install` is removed by the next `make apply`. Recommended packages are not installed: read them in `apt show`
and list the one that is needed. Nothing from outside Debian's repositories, and the ones already in `etc/apt`, without
Alex's yes, and never `curl ... | sh`.

## Update

1. `apt list --upgradable` shows what is known; Alex runs `sudo apt-get update` first for the latest.
   `apt-get -s full-upgrade` rehearses it, without root.
2. Tell Alex what would change, above all `linux-image-*` (the kernel), firmware, `mesa`, `sway`, `pipewire`,
   `openssh-server`, `libc6` and `systemd`, and whether anything would be **removed**. Alex runs
   `sudo apt full-upgrade`.
3. Read the output for errors (`pane read 200`). `find /etc -name '*.dpkg-dist' -o -name '*.dpkg-new'` lists new default
   configs that were not installed; compare them with ours.
4. After a kernel or firmware update `fleet-status` asks for a reboot. Tell Alex; never reboot yourself.

`/var/log/apt/history.log` says what was done. Going back to an older version is rarely possible: Debian's mirrors keep
only the newest. Moving to a new Debian release is its own project: only when Alex asks.

barec itself is not a package: `barec-update`, and `barec-update --rollback`. Both run as you, without root.
