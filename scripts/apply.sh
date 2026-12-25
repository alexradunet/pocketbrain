#!/bin/sh
# Converge this Debian machine to common/, the modules/ that the file `fleet` gives it, and hosts/HOST/.
#   apply.sh          apply, then prove convergence
#   apply.sh --check  report drift only; exit 2 if there is any
# /etc/fleet.conf, written by install.sh, says which host this is, and whose.
set -eu
umask 022
export LC_ALL=C DEBIAN_FRONTEND=noninteractive
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fail() { echo "Error: $*" >&2; exit 1; }

. /etc/os-release
[ "$ID" = debian ] || fail "this is $ID, not Debian; nothing was changed"
[ "$(id -u)" -eq 0 ] || exec sudo "$ROOT/scripts/apply.sh" "$@"
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

case "$#:${1:-}" in
    0:) CHECK=0 ;;
    1:--check) CHECK=1 ;;
    *) echo "Usage: $0 [--check]" >&2; exit 1 ;;
esac

HOST='' FLEET_USER=''
[ -f /etc/fleet.conf ] || fail "no /etc/fleet.conf: set this machine up with install.sh"
. /etc/fleet.conf
case $FLEET_USER in '' | root | *[!a-z0-9_-]*) fail "/etc/fleet.conf: bad FLEET_USER '$FLEET_USER'" ;; esac
HOME_DIR=$(getent passwd "$FLEET_USER" | cut -d: -f6)
[ -d "$HOME_DIR" ] || fail "there is no user $FLEET_USER"
GROUP=$(id -gn "$FLEET_USER")
[ "$VERSION_ID" = 13 ] || fail "this is made for Debian 13, not $VERSION_ID"

DRIFT=0
STATE=/var/lib/fleet # what the image came with, and what fleet enabled
BACKUP=/var/backups/fleet/$(date +%Y%m%d-%H%M%S)
tmp=$(mktemp -d)
chmod 755 "$tmp" # the user copies their own files from it
WANT=$tmp # the merged desired state: packages, services, rootfs/, home/
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

has() { command -v "$1" >/dev/null 2>&1; }
# One apply at a time: fleet-pull's and one by hand would undo each other's work. --check only looks.
if [ "$CHECK" = 0 ]; then
    mkdir -p "$STATE"
    exec 8> "$STATE/apply.lock"
    flock -w 300 8 || fail "another apply is still running"
fi
# Report a difference. Succeeds only when it should also be fixed.
change() { DRIFT=1; echo "* $*"; [ "$CHECK" = 0 ]; }
apt() { apt-get -q -y -o APT::Install-Recommends=false -o DPkg::Lock::Timeout=300 \
    -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"; }

"$ROOT/scripts/merge.sh" "$HOST" "$WANT" || exit 1

### Files ####################################################################

# Git stores only the executable bit, so stricter modes are listed here.
mode_of() {
    case $1 in
        # proot makes whatever root opens writable to its owner; sudo takes 640 too.
        etc/sudoers.d/*) if [ -d /run/systemd/system ]; then echo 440; else echo 640; fi ;;
        *) if [ -x "$WANT/rootfs/$1" ]; then echo 755; else echo 644; fi ;;
    esac
}

in_sync() { # path relative to /
    src=$WANT/rootfs/$1
    if [ -L "$src" ]; then
        [ -L "/$1" ] && [ "$(readlink "$src")" = "$(readlink "/$1")" ]
    else
        [ -f "/$1" ] && [ ! -L "/$1" ] && cmp -s "$src" "/$1" &&
            [ "$(stat -c %a:%u:%g "/$1")" = "$(mode_of "$1"):0:0" ]
    fi
}

backup() { # absolute path
    if [ -e "$1" ] || [ -L "$1" ]; then
        mkdir -p "$BACKUP${1%/*}" && chmod 700 "$BACKUP" && cp -a "$1" "$BACKUP$1" ||
            fail "cannot back up $1"
    fi
}

sync_file() { # path relative to /; succeeds only if it was changed
    if in_sync "$1"; then return 1; fi
    src=$WANT/rootfs/$1
    if [ -f "/$1" ] && [ ! -L "$src" ]; then diff -u "/$1" "$src" || :; fi
    change "file /$1" || return 1
    backup "/$1"
    mkdir -p "/${1%/*}" || fail "cannot create /${1%/*}"
    if [ -L "$src" ]; then
        ln -sfn "$(readlink "$src")" "/$1" || fail "cannot link /$1"
    else
        # No dot-suffix: a half-written file in a .d directory must not be read.
        install -o root -g root -m "$(mode_of "$1")" "$src" "/$1.new~" &&
            mv -f "/$1.new~" "/$1" || fail "cannot install /$1"
    fi
}

# Files under home/ belong to the user. Written as the user, never as root, so nothing in the
# home directory can redirect a privileged write. Their owner is read as the user too: in proot,
# root sees every file as its own.
sync_home() { # path relative to the home directory
    src=$WANT/home/$1 dst=$HOME_DIR/$1
    if [ -x "$src" ]; then mode=755; else mode=644; fi
    if [ -f "$dst" ] && [ ! -L "$dst" ] && cmp -s "$src" "$dst" &&
        [ "$(runuser -u "$FLEET_USER" -- stat -c %a:%U:%G "$dst")" = "$mode:$FLEET_USER:$GROUP" ]; then return; fi
    if [ -f "$dst" ]; then diff -u "$dst" "$src" || :; fi
    change "file $dst" || return 0
    backup "$dst"
    # ssh wants ~/.ssh to be the user's alone, also when this is what creates it.
    runuser -u "$FLEET_USER" -- sh -c 'umask 022
        case $2 in "$4"/.ssh/*) mkdir -p -m 700 "$4/.ssh" ;; esac
        mkdir -p "${2%/*}" && cp "$1" "$2.new" &&
        chmod "$3" "$2.new" && mv -f "$2.new" "$2"' sh "$src" "$dst" "$mode" "$HOME_DIR" ||
        fail "cannot install $dst"
}

### Guards: never lock ourselves out #########################################

ssh_wanted=0
if grep -Fqx openssh-server "$WANT/packages"; then
    ssh_wanted=1
    [ -s "$HOME_DIR/.ssh/authorized_keys" ] || fail "$FLEET_USER has no authorized_keys"
    id -nG "$FLEET_USER" | tr ' ' '\n' | grep -Fqx sudo ||
        fail "$FLEET_USER is not in the group sudo, which SSH lets in"
fi

for f in "$WANT"/rootfs/etc/sudoers.d/*; do
    [ -e "$f" ] || continue
    if has visudo; then visudo -cqf "$f" || fail "invalid sudo config: $f"; fi
done

### Packages #################################################################

apt_changed=0
# Signing keys first: apt rejects a repository whose key it does not have.
for f in $(cd "$WANT/rootfs" && find etc/apt -type f | sort -k1,1 | awk '/keyrings/ { print; next } { rest = rest $0 "\n" } END { printf "%s", rest }'); do
    if sync_file "$f"; then apt_changed=1; fi
done
# sshd must not run with Debian's defaults, passwords included, even for a moment.
if [ "$ssh_wanted$CHECK" = 10 ] && ! has sshd; then
    for f in $(cd "$WANT/rootfs" && find etc/ssh -type f); do sync_file "$f" || :; done
fi

# "Manual" is apt's word for what somebody asked for, as opposed to dependencies. What the image
# or the Debian installer asked for (kernel, bootloader) is kept: it is
# written down at the first apply. Anything asked for since then must be listed.
apt-mark showmanual | sort -u > "$tmp/manual"
if [ -f "$STATE/baseline" ]; then cp "$STATE/baseline" "$tmp/baseline"
else
    cp "$tmp/manual" "$tmp/baseline"
    if [ "$CHECK" = 0 ]; then mkdir -p "$STATE"; cp "$tmp/manual" "$STATE/baseline"; fi
fi
# Unless the host lists it as unwanted: then it goes like anything else unlisted.
comm -23 "$tmp/baseline" "$WANT/unwanted" | sort -u - "$WANT/packages" > "$tmp/keep"
add=$(comm -23 "$WANT/packages" "$tmp/manual" | xargs)
del=$(comm -13 "$tmp/keep" "$tmp/manual" | xargs)
# Word splitting is intended: package names contain no whitespace.
if [ -n "$add" ] && change "install packages: $add"; then
    apt update
    apt install $add
    apt-mark manual $add >/dev/null
elif [ "$apt_changed" = 1 ]; then apt update
fi

# Services go before the packages that hold them.
touch "$tmp/ours"
if [ -f "$STATE/services" ]; then sort -u "$STATE/services" > "$tmp/ours"; fi
sed "s/%u/$FLEET_USER/g" "$WANT/services" | sort -u > "$tmp/units"
for s in $(comm -13 "$tmp/units" "$tmp/ours"); do
    if change "disable service $s"; then
        if systemctl cat "$s" >/dev/null 2>&1; then systemctl disable --now "$s"; fi
        grep -Fvx -- "$s" "$STATE/services" > "$STATE/services.new" || :
        mv "$STATE/services.new" "$STATE/services"
    fi
done

if [ -n "$del" ] && change "remove packages: $del"; then
    # Not `remove`, which would take along whatever depends on them: they become dependencies
    # like any other, and go when nothing needs them.
    apt-mark auto $del >/dev/null
    apt-get -s -o APT::Get::AutomaticRemove=true autoremove | awk '$1 == "Remv" { print $2 }' | sort -u > "$tmp/gone"
    if comm -12 "$tmp/gone" "$tmp/keep" | grep -q .; then
        apt-mark manual $del >/dev/null
        fail "removing them would also remove: $(comm -12 "$tmp/gone" "$tmp/keep" | xargs)"
    fi
    apt autoremove
fi

### Validate access-critical files before installing them ####################

if [ "$ssh_wanted" = 1 ] && has sshd; then
    grep -q '^Include /etc/ssh/sshd_config.d/\*.conf' /etc/ssh/sshd_config ||
        fail "/etc/ssh/sshd_config must include sshd_config.d/*.conf"
    {
        echo "Include $WANT/rootfs/etc/ssh/sshd_config.d/*.conf"
        cat /etc/ssh/sshd_config
    } > "$tmp/sshd_config"
    mkdir -p /run/sshd
    sshd -T -f "$tmp/sshd_config" > "$tmp/sshd" || fail "invalid sshd config"
    for s in 'Port 22' 'PubkeyAuthentication yes' 'PasswordAuthentication no' 'AllowGroups sudo'; do
        grep -Fiqx "$s" "$tmp/sshd" || fail "sshd config must keep: $s"
    done
fi

nft_wanted=0
if [ -f "$WANT/rootfs/etc/nftables.conf" ] && has nft; then
    nft_wanted=1
    # Load the rules in a throwaway network namespace to get their normal form.
    unshare -n sh -c 'nft -f "$1" && nft list table inet filter' sh \
        "$WANT/rootfs/etc/nftables.conf" > "$tmp/nft" || fail "invalid nftables rules"
    if [ "$ssh_wanted" = 1 ]; then
        grep -q '^[[:space:]]*tcp dport 22 accept$' "$tmp/nft" || fail "firewall must allow SSH"
    fi
fi

### Remaining files, and the runtime state they control ######################

ssh_changed=0 sysctl_changed=0 units_changed=0 fonts_changed=0
for f in $(cd "$WANT/rootfs" && find * -type f -o -type l | grep -v '^etc/apt/' | sort); do
    if sync_file "$f"; then
        case $f in
            etc/ssh/*) ssh_changed=1 ;;
            etc/sysctl.d/*) sysctl_changed=1 ;;
            etc/systemd/*) units_changed=1 ;;
            usr/local/share/fonts/*) fonts_changed=1 ;;
        esac
    fi
done

# -L: a link in home/ is installed as a copy, so two places can share one source.
for f in $(cd "$WANT/home" && find -L . -type f | sed 's|^\./||' | sort); do sync_home "$f"; done

# A file that leaves the repo leaves the machine: /var/lib/fleet/files lists what fleet installed.
# Nothing is removed before that list exists. A file a Debian package also ships stays: without it
# the package would be broken (nftables without /etc/nftables.conf, for one).
{
    (cd "$WANT/rootfs" && find * -type f -o -type l) | sed 's|^|/|'
    (cd "$WANT/home" && find -L . -type f) | sed "s|^\.|$HOME_DIR|"
} | sort -u > "$tmp/files"
if [ -f "$STATE/files" ]; then
    sort -u "$STATE/files" | comm -13 "$tmp/files" - > "$tmp/stale"
    while read -r f; do
        [ -f "$f" ] || [ -L "$f" ] || continue
        case $f in "$HOME_DIR"/*) ;; *)
            if pkg=$(dpkg-query -S "$f" 2>/dev/null); then
                echo "  $f: no longer in the repo; left in place, as ${pkg%%:*} ships it"
                continue
            fi
        esac
        change "remove file $f" || continue
        backup "$f"
        case $f in
            "$HOME_DIR"/*) runuser -u "$FLEET_USER" -- rm -f -- "$f" || fail "cannot remove $f" ;;
            *)
                rm -f -- "$f" || fail "cannot remove $f"
                case $f in
                    /etc/ssh/*) ssh_changed=1 ;;
                    /etc/sysctl.d/*) sysctl_changed=1 ;;
                    /etc/systemd/*) units_changed=1 ;;
                    /usr/local/share/fonts/*) fonts_changed=1 ;;
                esac
                ;;
        esac
    done < "$tmp/stale"
fi
if [ "$CHECK" = 0 ]; then mkdir -p "$STATE" && cp "$tmp/files" "$STATE/files"; fi

# Where SSH was taken off a machine, its files go too, and there is no sshd left to tell.
if [ "$ssh_changed" = 1 ] && has sshd; then
    sshd -t
    systemctl try-reload-or-restart ssh.service
fi
if [ "$sysctl_changed" = 1 ]; then systemctl restart systemd-sysctl.service; fi
if [ "$units_changed" = 1 ]; then
    systemctl daemon-reload
    # A running timer keeps its old schedule otherwise.
    for s in $(grep '\.timer$' "$tmp/units"); do systemctl try-restart "$s"; done
fi
if [ "$fonts_changed" = 1 ] && has fc-cache; then fc-cache -f; fi

if [ "$nft_wanted" = 1 ]; then
    nft list table inet filter > "$tmp/nft.now" 2>/dev/null || :
    if ! cmp -s "$tmp/nft" "$tmp/nft.now"; then
        diff -u "$tmp/nft.now" "$tmp/nft" || :
        if change "active firewall rules"; then nft -f /etc/nftables.conf; fi
    fi
fi

### Services #################################################################

# Debian enables a package's services when it is installed. Listed ones must be on; those that
# fleet turned on are turned off again when their line goes.
for s in $(cat "$tmp/units"); do
    if ! systemctl is-enabled -q "$s" 2>/dev/null; then
        if change "enable service $s"; then systemctl enable "$s"; fi
    fi
    # Systemd skips a unit whose conditions fail, such as Bluetooth without a Bluetooth chip.
    if systemctl cat "$s" >/dev/null 2>&1 && ! systemd-analyze condition --unit="$s" >/dev/null 2>&1; then continue; fi
    if ! systemctl is-active -q "$s"; then
        if change "start service $s"; then systemctl start "$s"; fi
    fi
done
if [ "$CHECK" = 0 ]; then cp "$tmp/units" "$STATE/services"; fi

### Generated user state #####################################################

# Hooks run as the user, after packages and files are in place. Check must be read-only;
# apply must repair the drift so that the verification pass can succeed.
for hook in "$WANT"/rootfs/usr/local/lib/fleet/apply.d/*; do
    [ -f "$hook" ] || continue
    # Run the desired version: on the first apply it has not been installed yet. The merged
    # tree is root-owned and read-only to the user, so a hook cannot replace itself mid-apply.
    if runuser -u "$FLEET_USER" -- env HOME="$HOME_DIR" "$hook" check; then continue; fi
    if change "apply hook ${hook##*/}"; then
        runuser -u "$FLEET_USER" -- env HOME="$HOME_DIR" "$hook" apply ||
            fail "apply hook ${hook##*/} failed"
    fi
done

### Result ###################################################################

# What apply replaced or deleted is kept for 90 days.
if [ "$CHECK" = 0 ] && [ -d /var/backups/fleet ]; then
    find /var/backups/fleet -mindepth 1 -maxdepth 1 -type d -mtime +90 -exec rm -rf {} +
fi

if [ "$DRIFT" = 0 ]; then
    echo "In sync: no changes."
elif [ "$CHECK" = 1 ]; then
    echo "Drift found: 'make apply' would make the changes marked with *."
    exit 2
else
    "$ROOT/scripts/apply.sh" --check || fail "the machine did not converge"
    if [ "$ssh_wanted" = 1 ]; then echo "Applied. Test a new SSH login before closing this session."
    else echo "Applied."; fi
fi
