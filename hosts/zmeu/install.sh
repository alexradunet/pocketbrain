#!/bin/sh
# Turn a fresh Alpine install on zmeu into the laptop described in this repository.
# As root on a text console, after the first boot. It can be run again:
#   wget -O install.sh https://raw.githubusercontent.com/alexradunet/alpine-fleet/main/hosts/zmeu/install.sh
#   sh install.sh
set -eu
url=https://github.com/alexradunet/alpine-fleet.git
repo=/home/alex/Projects/alpine-fleet
fail() { echo "Error: $*" >&2; exit 1; }
yes() { printf '%s [y/N] ' "$1"; read -r a; [ "$a" = y ]; }

[ "$(id -u)" -eq 0 ] || fail "run this as root"
[ "$(hostname)" = zmeu ] || fail "this machine is $(hostname), not zmeu"
id alex >/dev/null 2>&1 || fail "there is no user alex"
[ -s /home/alex/.ssh/authorized_keys ] || fail "alex has no ~/.ssh/authorized_keys"
if ! { command -v cryptsetup && cryptsetup status root; } >/dev/null 2>&1; then
    yes "The disk does not look encrypted. Continue anyway?" || exit 1
fi

# From a desktop's terminal, apply would end that desktop, and itself with it.
case $(tty) in
    /dev/tty[0-9]*) ;;
    *) fail "run this on a text console: Ctrl+Alt+F3, log in as root" ;;
esac

setup-apkrepos -o
apk add -U git make
if [ -d "$repo" ]; then
    su alex -c "git -C $repo pull --ff-only"
else
    su alex -c "mkdir -p ${repo%/*} && git clone $url $repo"
fi

rc=0; "$repo/scripts/apply.sh" --check || rc=$?
case $rc in
    0) echo "Nothing left to do."; exit ;;
    2) ;;
    *) fail "the plan failed; nothing was applied" ;;
esac
echo
yes "Apply the plan above, then restart?" || exit 1
"$repo/scripts/apply.sh"
reboot
