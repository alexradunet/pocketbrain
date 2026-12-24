---
name: pocketbrain-packages
description: Find, install, remove, explain or update software on pocketbrain with apk. Use when a command is missing,
  Alex wants a program, or updates, a new kernel or a reboot come up.
---
# Packages on pocketbrain (apk)

First ask whether something installed already does the job. Alex counts every package as a cost.

## Look (no root needed)

- find by name: `apk search -x NAME` (exact), `apk search WORD`; which package has a command: `apk search -e cmd:NAME`
- versions and where from: `apk policy NAME`; what it is: `apk info -d NAME`; its files: `apk info -L NAME`
- which package owns a file: `apk info -W /path`; what needs it: `apk info -r NAME`; what it needs: `apk info -R NAME`
- what an install or removal would do: `doas -n apk add -s NAME`, `doas -n apk del -s NAME`

Alpine splits packages: `NAME-doc` has the man pages, `NAME-dev` the headers, `NAME-openrc` the service script.
Programs built for glibc usually do not run here (musl): look for a static or musl build.

## Install and remove

Add or delete the line in `hosts/pocketbrain/world` and apply (`pocketbrain-change`). A package from a plain `apk add` is removed by the
next `make apply`. Nothing from outside Alpine's own repositories without Alex's yes, and never `curl ... | sh`.

## Update

1. `doas -n apk update`, then `apk version -l '<'` lists what is waiting. `doas -n apk upgrade -s` rehearses it.
2. Tell Alex what would change, above all `linux-virt` (the kernel), `openssh`, `openssl`, `musl` and `apk-tools`, and
   ask. Then `doas -n apk upgrade`.
3. Read the output for errors. `doas -n find /etc -name '*.apk-new'` lists new default configs apk did not install;
   compare them with ours.
4. Restart services whose package or libraries changed: `doas -n sshd -t && doas -n rc-service sshd restart`.
5. After a kernel update `pocketbrain-status` asks for a reboot. Tell Alex; never reboot yourself. The old kernel's
   modules are already gone, so don't leave it for weeks.

There is no undo: apk keeps no history to go back to and Alpine's mirrors drop old versions. `/var/log/apk.log` says
what was done. Moving to a new Alpine release is its own project: only when Alex asks.

barec itself is not a package: `barec-update`, and `barec-update --rollback`.
