#!/bin/sh
# Turn a fresh Debian into one of the fleet. It can be run again.
#   sudo sh install.sh [-y] ROLE [HOSTNAME]
# ROLE is server, desktop, laptop or android; HOSTNAME renames the machine. -y skips the question.
# Settings, as in `sudo FLEET_USER=ana sh install.sh server`:
#   FLEET_USER  the machine's user, created if missing. Default: alex; on Android, the one there is
#   FLEET_KEYS  where to get the SSH keys of a user who has none
#   FLEET_REPO, FLEET_REF  another repository or branch
set -eu
repo=${FLEET_REPO:-https://github.com/alexradunet/alpine-fleet.git}
ref=${FLEET_REF:-main}
keys=${FLEET_KEYS:-https://github.com/alexradunet.keys}
fail() { echo "Error: $*" >&2; exit 1; }
usage() { sed -n '3,4p' "$0" >&2; exit 1; }

yes=0
if [ "${1:-}" = -y ]; then yes=1; shift; fi
[ $# -ge 1 ] && [ $# -le 2 ] || usage
role=$1 host=${2:-$(hostname)}
case $role in server | desktop | laptop | android) ;; *) usage ;; esac
case $host in '' | -* | *[!a-z0-9-]*) fail "not a hostname: $host" ;; esac
[ "$(id -u)" -eq 0 ] || fail "run this as root: sudo sh install.sh $role"
. /etc/os-release
[ "$ID:${VERSION_ID:-}" = debian:13 ] || fail "this needs Debian 13; this is $PRETTY_NAME"
export DEBIAN_FRONTEND=noninteractive PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

### The user #################################################################

if [ "$role" = android ]; then
    user=${FLEET_USER:-$(id -un 1000)} || fail "there is no user with ID 1000; set FLEET_USER"
else
    user=${FLEET_USER:-alex}
fi

# What the image came with, before anything is added: apply never removes it.
if [ ! -f /var/lib/fleet/baseline ]; then
    mkdir -p /var/lib/fleet
    apt-mark showmanual | LC_ALL=C sort -u > /var/lib/fleet/baseline
fi
apt-get -q update
apt-get -q -y -o DPkg::Lock::Timeout=300 install --no-install-recommends ca-certificates curl git make sudo

if ! id "$user" >/dev/null 2>&1; then
    [ "$role" != android ] || fail "there is no user $user"
    useradd --create-home --user-group --shell /bin/bash "$user"
fi
usermod -aG sudo "$user"
# A server is entered with a key; at a desktop somebody types a password.
if [ "$role" = desktop ] || [ "$role" = laptop ]; then
    case $(passwd -S "$user" | cut -d' ' -f2) in
        P) ;;
        *) if [ "$yes" = 0 ]; then echo "Choose a password for $user:"; passwd "$user"
           else echo "Warning: $user has no password: set one with 'passwd $user'" >&2; fi ;;
    esac
fi

home=$(getent passwd "$user" | cut -d: -f6)
as_user() { runuser -u "$user" -- env HOME="$home" "$@"; }

if [ "$role" != android ] && [ ! -s "$home/.ssh/authorized_keys" ]; then
    new=$(curl -fsSL "$keys") && [ -n "$new" ] || fail "cannot get SSH keys from $keys"
    echo "SSH keys for $user, from $keys:"
    printf '%s\n' "$new" | ssh-keygen -lf - 2>/dev/null || printf '%s\n' "$new"
    printf '%s\n' "$new" | as_user sh -c 'umask 077; mkdir -p ~/.ssh && cat > ~/.ssh/authorized_keys'
fi

### The hostname, which selects hosts/HOSTNAME ###############################

if [ "$host" != "$(hostname)" ]; then hostnamectl set-hostname "$host"; fi
# sudo and others look the name up.
if ! getent hosts "$host" >/dev/null; then echo "127.0.1.1 $host" >> /etc/hosts; fi

### The repository ###########################################################

dir=$home/Projects/fleet
if [ -d "$dir" ]; then
    as_user git -C "$dir" pull --ff-only
else
    as_user mkdir -p "$home/Projects"
    as_user git clone -b "$ref" "$repo" "$dir"
fi

cat > /etc/fleet.conf <<EOF
# Which of the fleet this machine is. Written by install.sh, read by scripts/apply.sh.
ROLE=$role
FLEET_USER=$user
REPO=$dir
EOF

### Apply ####################################################################

rc=0; "$dir/scripts/apply.sh" --check || rc=$?
case $rc in
    0) echo "Nothing left to do."; exit ;;
    2) ;;
    *) fail "the plan failed; nothing was applied" ;;
esac
if [ "$yes" = 0 ]; then
    printf '\nApply the plan above? [y/N] '
    read -r answer
    [ "$answer" = y ] || exit 1
fi
"$dir/scripts/apply.sh"

echo
case $role in
    server) echo "Done. From another terminal, check that this works: ssh $user@$host" ;;
    android) echo "Done. Open a new tab in the Terminal app to use it." ;;
    *) echo "Done. Restart, then log in as $user on the first console: Sway starts." ;;
esac
