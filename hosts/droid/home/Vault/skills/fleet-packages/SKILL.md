---
name: fleet-packages
description: Find, install, remove, explain or update software on droid, the tablet, with apt. Use when a command is
  missing, Alex wants a program, or updates come up.
---
# Packages on droid (apt)

First ask whether something installed already does the job. Alex counts every package as a cost, and the tablet's disk
is small.

## Look (no root needed)

- find: `apt search WORD`, `apt search --names-only WORD`; versions and where from: `apt policy NAME`
- what it is and needs: `apt show NAME`; its files: `dpkg -L NAME`; which package owns a file: `dpkg -S /path`
- why it is here: `apt-mark showmanual | grep -x NAME`, `apt-cache rdepends --installed NAME`
- what an install or removal would do: `apt-get -s install --no-install-recommends NAME`, `apt-get -s remove NAME`

## Install and remove

Add or delete the line in `hosts/droid/packages` and apply (`fleet-change`). A package from a plain `apt install` is
removed by the next `make apply`. Recommended packages are not installed: read them in `apt show` and list the one that
is needed. What came with the image is in `/var/lib/fleet/baseline` and stays; never remove it. Nothing from outside
Debian's own repositories without Alex's yes, and never `curl ... | sh`. There is no screen here, so no graphical
programs, and no systemd, so no packages that only bring a service.

## Update

1. `sudo -n apt-get update`, then `apt list --upgradable`. `apt-get -s full-upgrade` rehearses it.
2. Tell Alex what would change, above all `libc6` and the image's own packages, and whether anything would be
   **removed**, and ask. Then `sudo -n DEBIAN_FRONTEND=noninteractive apt-get -y -o Dpkg::Options::=--force-confold full-upgrade`.
3. Read the output for errors. `sudo -n find /etc -name '*.dpkg-dist' -o -name '*.dpkg-new'` lists new default configs
   that were not installed; compare them with ours.

The kernel is Android's, not a package here: there is no kernel update, and a restart is logging
out and in again from Termux. Termux's own packages (`pkg`) are Alex's to update, outside. Moving to a new Debian release is its own project: only when Alex asks.

barec itself is not a package: `barec-update`, and `barec-update --rollback`.
