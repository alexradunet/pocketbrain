#!/bin/sh
# Turn a fresh Alpine install on zmeu into the laptop described in this repository.
# Once, as root, after the first boot:
#   wget https://raw.githubusercontent.com/alexradunet/pocketbrain/main/hosts/zmeu/install.sh
#   sh install.sh
set -eu
url=https://github.com/alexradunet/pocketbrain.git
repo=/home/alex/Projects/pocketbrain
fail() { echo "Error: $*" >&2; exit 1; }
yes() { printf '%s [y/N] ' "$1"; read -r a; [ "$a" = y ]; }

[ "$(id -u)" -eq 0 ] || fail "run this as root"
[ "$(hostname)" = zmeu ] || fail "this machine is $(hostname), not zmeu"
id alex >/dev/null 2>&1 || fail "there is no user alex"
[ -s /home/alex/.ssh/authorized_keys ] || fail "alex has no ~/.ssh/authorized_keys"
if ! { command -v cryptsetup && cryptsetup status root; } >/dev/null 2>&1; then
    yes "The disk does not look encrypted. Continue anyway?" || exit 1
fi

setup-apkrepos -o
apk add -U git make
if [ -d "$repo" ]; then
    su alex -c "git -C $repo pull --ff-only"
else
    su alex -c "mkdir -p ${repo%/*} && git clone $url $repo"
fi

BROWSER=librewolf setup-desktop gnome

rc=0; "$repo/scripts/apply.sh" --check || rc=$?
case $rc in
    0) echo "Nothing left to do."; exit ;;
    2) ;;
    *) fail "the plan failed; nothing was applied" ;;
esac
echo
echo "The login screen may appear before this is done. Leave it: the laptop restarts by itself."
echo "If it has not after a few minutes, press Ctrl+Alt+F1 to read what went wrong."
yes "Apply the plan above, then restart?" || exit 1
"$repo/scripts/apply.sh"
reboot
