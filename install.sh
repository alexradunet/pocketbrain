#!/bin/sh
# Turn a fresh Debian into one of the fleet. It can be run again.
#   sudo sh install.sh [-y] HOST [HOSTNAME]
# HOST is one of the file `fleet`: server, laptop or droid (Termux on Android). HOSTNAME, for a second server or so, is
# otherwise the same. -y skips the question.
# Settings, as in `sudo FLEET_USER=ana sh install.sh server`:
#   FLEET_USER  the machine's user, created if missing. Default: alex
#   FLEET_KEYS  server only: a file or URL with the SSH keys of a user who has none. Default: those of the user
#               who ran sudo, such as the provider's `debian`
#   FLEET_SERVER  the server's address, for `ssh server` (laptop, droid). Kept out of the repo, in
#               ~/.ssh/config.d/server
#   FLEET_REPO, FLEET_REF  another repository or branch
set -eu
repo=${FLEET_REPO:-https://github.com/alexradunet/debian-fleet.git}
ref=${FLEET_REF:-main}
keys=${FLEET_KEYS:-}
fail() { echo "Error: $*" >&2; exit 1; }
usage() { sed -n "3,5p" "$0" >&2; exit 1; }

yes=0
if [ "${1:-}" = -y ]; then yes=1; shift; fi
[ $# -ge 1 ] && [ $# -le 2 ] || usage
host=$1 name=${2:-$1}
case $host in '' | -* | *[!a-z0-9-]*) usage ;; esac
case $name in '' | -* | *[!a-z0-9-]*) fail "not a hostname: $name" ;; esac
[ "$(id -u)" -eq 0 ] || fail "run this as root: sudo sh install.sh $host"
. /etc/os-release
[ "$ID:${VERSION_ID:-}" = debian:13 ] || fail "this needs Debian 13; this is $PRETTY_NAME"
export DEBIAN_FRONTEND=noninteractive PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

### The user #################################################################

user=${FLEET_USER:-alex}
# In proot the name is given at login, and other machines know this one by it.
if [ "$host" = droid ] && [ "$name" != "$(hostname)" ]; then
    fail "in Termux, log in with: proot-distro login debian --hostname $name"
fi

# What the image came with, before anything is added: apply never removes it.
if [ ! -f /var/lib/fleet/baseline ]; then
    mkdir -p /var/lib/fleet
    apt-mark showmanual | LC_ALL=C sort -u > /var/lib/fleet/baseline
fi
apt-get -q update
apt-get -q -y -o DPkg::Lock::Timeout=300 install --no-install-recommends ca-certificates curl git make sudo

if ! id "$user" >/dev/null 2>&1; then
    useradd --create-home --user-group --shell /bin/bash "$user"
fi
usermod -aG sudo "$user"
# A server is entered with a key, droid through Termux; at a laptop somebody types a password.
if [ "$host" = laptop ]; then
    case $(passwd -S "$user" | cut -d' ' -f2) in
        P) ;;
        *) if [ "$yes" = 0 ]; then echo "Choose a password for $user:"; passwd "$user"
           else echo "Warning: $user has no password: set one with 'passwd $user'" >&2; fi ;;
    esac
fi

home=$(getent passwd "$user" | cut -d: -f6)
as_user() { runuser -u "$user" -- env HOME="$home" "$@"; }

# Only the server takes SSH logins, so only it needs keys to let in.
if [ "$host" = server ] && [ ! -s "$home/.ssh/authorized_keys" ]; then
    if [ -z "$keys" ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != "$user" ]; then
        keys=$(getent passwd "$SUDO_USER" | cut -d: -f6)/.ssh/authorized_keys
    fi
    [ -n "$keys" ] || fail "$user has no SSH keys: give them, as in FLEET_KEYS=/root/keys.pub sh install.sh ..."
    case $keys in
        *://*) new=$(curl -fsSL "$keys") ;;
        *) new=$(grep -E '^[^#]' "$keys") ;;
    esac && [ -n "$new" ] || fail "cannot get SSH keys from $keys"
    echo "SSH keys for $user, from $keys:"
    printf '%s\n' "$new" | ssh-keygen -lf - 2>/dev/null || printf '%s\n' "$new"
    printf '%s\n' "$new" | as_user sh -c 'umask 077; mkdir -p ~/.ssh && cat > ~/.ssh/authorized_keys'
fi

# `ssh server`: the address goes in an untracked file, so it never reaches the public repository.
server=${FLEET_SERVER:-}
case $server in *[!A-Za-z0-9.:-]*) fail "not an address: $server" ;; esac
if [ "$host" != server ] && [ -n "$server" ] && [ ! -e "$home/.ssh/config.d/server" ]; then
    printf '%s\n' "# Not in the repo, so the server's address stays private (README: The server's address)." \
        "Host server" "    HostName $server" "    User $user" |
        as_user sh -c 'umask 077; mkdir -p ~/.ssh/config.d && cat > ~/.ssh/config.d/server'
fi

### The repository ###########################################################

dir=$home/Projects/debian-fleet
if [ -d "$dir" ]; then
    as_user git -C "$dir" pull --ff-only
else
    as_user mkdir -p "$home/Projects"
    as_user git clone -b "$ref" "$repo" "$dir"
fi
# Fetch stays public HTTPS; push goes over SSH (README: Pushing to GitHub).
if [ "$repo" = https://github.com/alexradunet/debian-fleet.git ]; then
    case $host in
        server) push=github-fleet:alexradunet/debian-fleet.git ;;
        *) push=git@github.com:alexradunet/debian-fleet.git ;;
    esac
    as_user git -C "$dir" config remote.origin.pushurl "$push"
fi

# Before the machine takes the name. The file `fleet` says which hosts there are.
hosts=$(as_user "$dir/scripts/merge.sh" --hosts) || fail "the repository's file fleet is not right"
echo "$hosts" | grep -Fqx -- "$host" || fail "there is no host $host; there are: $(echo "$hosts" | xargs)"

### The hostname ############################################################

if [ "$name" != "$(hostname)" ]; then hostnamectl set-hostname "$name"; fi
# sudo and others look the name up.
if ! getent hosts "$name" >/dev/null; then echo "127.0.1.1 $name" >> /etc/hosts; fi

cat > /etc/fleet.conf <<EOF
# Which of the fleet this machine is. Written by install.sh, read by scripts/apply.sh and fleet-pull.
HOST=$host
FLEET_USER=$user
REPO=$dir
REMOTE=$repo
BRANCH=$ref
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
case $host in
    server) echo "Done. From another terminal, check that this works: ssh $user@$name" ;;
    droid) echo "Done. Log out, then in Termux: proot-distro login debian --user $user --hostname $name" ;;
    *) echo "Done. Restart, then log in as $user on the first console: Sway starts." ;;
esac
[ "$host" = server ] || echo "Then run fleet-enrol, to let this machine in on the server and join the vault."
