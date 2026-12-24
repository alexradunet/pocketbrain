#!/bin/sh
# Converge this Alpine host to common/ plus hosts/<its hostname>/.
#   apply.sh          apply, then prove convergence
#   apply.sh --check  report drift only; exit 2 if there is any
set -eu
umask 022
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ "$(id -u)" -eq 0 ] || exec doas "$ROOT/scripts/apply.sh" "$@"

case "$#:${1:-}" in
    0:) CHECK=0 ;;
    1:--check) CHECK=1 ;;
    *) echo "Usage: $0 [--check]" >&2; exit 1 ;;
esac

DRIFT=0
BACKUP=/var/backups/pocketbrain/$(date +%Y%m%d-%H%M%S)
tmp=$(mktemp -d)
chmod 755 "$tmp" # alex copies his own files from it
WANT=$tmp # the merged desired state: world, services, rootfs/, home/
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM

fail() { echo "Error: $*" >&2; exit 1; }
has() { command -v "$1" >/dev/null 2>&1; }
# Report a difference. Succeeds only when it should also be fixed.
change() { DRIFT=1; echo "* $*"; [ "$CHECK" = 0 ]; }
# Strip version and repository constraints: foo~1.2@edge -> foo
names() { sed 's/[@<>=~].*//' "$1" | sort -u; }

"$ROOT/scripts/merge.sh" "$(hostname)" "$WANT" || exit 1

### Files ####################################################################

# Git stores only the executable bit, so stricter modes are listed here.
mode_of() {
    case $1 in
        etc/doas.d/*|etc/crontabs/*) echo 600 ;;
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

sync_file() { # path relative to /; succeeds only if it was changed
    if in_sync "$1"; then return 1; fi
    src=$WANT/rootfs/$1
    if [ -f "/$1" ] && [ ! -L "$src" ]; then diff -u "/$1" "$src" || :; fi
    change "file /$1" || return 1
    if [ -e "/$1" ] || [ -L "/$1" ]; then
        mkdir -p "$BACKUP/${1%/*}" && chmod 700 "$BACKUP" && cp -a "/$1" "$BACKUP/$1" ||
            fail "cannot back up /$1"
    fi
    mkdir -p "/${1%/*}" || fail "cannot create /${1%/*}"
    if [ -L "$src" ]; then
        ln -sfn "$(readlink "$src")" "/$1" || fail "cannot link /$1"
    else
        install -o root -g root -m "$(mode_of "$1")" "$src" "/$1.new" &&
            mv -f "/$1.new" "/$1" || fail "cannot install /$1"
    fi
}

# Files under home/ belong to alex. Written as alex, never as root, so nothing in the
# home directory can redirect a privileged write.
sync_home() { # path relative to /home/alex
    src=$WANT/home/$1 dst=/home/alex/$1
    if [ -x "$src" ]; then mode=755; else mode=644; fi
    if [ -f "$dst" ] && [ ! -L "$dst" ] && cmp -s "$src" "$dst" &&
        [ "$(stat -c %a:%U:%G "$dst")" = "$mode:alex:alex" ]; then return; fi
    if [ -f "$dst" ]; then diff -u "$dst" "$src" || :; fi
    change "file $dst" || return 0
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        mkdir -p "$BACKUP${dst%/*}" && chmod 700 "$BACKUP" && cp -a "$dst" "$BACKUP$dst" ||
            fail "cannot back up $dst"
    fi
    su alex -s /bin/sh -c 'umask 022; mkdir -p "${2%/*}" && cp "$1" "$2.new" &&
        chmod "$3" "$2.new" && mv -f "$2.new" "$2"' sh "$src" "$dst" "$mode" ||
        fail "cannot install $dst"
}

### Guards: never lock ourselves out #########################################

release=$(cut -d. -f1,2 /etc/alpine-release)
grep -q "^http.*/v$release/main" "$WANT/rootfs/etc/apk/repositories" ||
    fail "rootfs/etc/apk/repositories does not match running Alpine $release"
[ -s /home/alex/.ssh/authorized_keys ] || fail "alex has no authorized_keys"

names "$tmp/world" > "$tmp/names"

### Packages #################################################################

# Signing keys first: apk rejects a repository whose key it does not have.
for f in $(cd "$WANT/rootfs" && find etc/apk/keys -type f | sort); do sync_file "$f" || :; done
sync_file etc/apk/repositories || :

sort -u /etc/apk/world > "$tmp/world.now"
names "$tmp/world.now" > "$tmp/names.now"
add=$(comm -23 "$tmp/world" "$tmp/world.now" | xargs)
del=$(comm -13 "$tmp/names" "$tmp/names.now" | xargs)
# Word splitting is intended: package names contain no whitespace.
if [ -n "$add" ] && change "install packages: $add"; then apk add -U $add; fi
# Services go before the packages that hold their scripts, but after the installs, which need the network.
(cd /etc/runlevels && find * -type l) | sort > "$tmp/services.now"
for e in $(comm -13 "$tmp/services" "$tmp/services.now"); do
    if change "disable service $e"; then
        rc-update del "${e#*/}" "${e%%/*}"
        # Stop it too, unless it only moved to another runlevel.
        grep -q "/${e#*/}\$" "$tmp/services" || rc-service --ifexists --ifstarted "${e#*/}" stop
    fi
done
if [ -n "$del" ] && change "remove packages: $del"; then apk del $del; fi

### Validate access-critical files before installing them ####################

for f in "$WANT"/rootfs/etc/doas.d/*.conf; do
    doas -C "$f" || fail "invalid doas config: $f"
done

if has sshd; then
    grep -q '^Include /etc/ssh/sshd_config.d/\*.conf' /etc/ssh/sshd_config ||
        fail "/etc/ssh/sshd_config must include sshd_config.d/*.conf"
    {
        echo "Include $WANT/rootfs/etc/ssh/sshd_config.d/*.conf"
        grep -v '^Include ' /etc/ssh/sshd_config
    } > "$tmp/sshd_config"
    sshd -T -f "$tmp/sshd_config" > "$tmp/sshd" || fail "invalid sshd config"
    for s in 'Port 22' 'PubkeyAuthentication yes' 'AllowUsers alex'; do
        grep -Fiqx "$s" "$tmp/sshd" || fail "sshd config must keep: $s"
    done
fi

if has nft; then
    # Load the rules in a throwaway network namespace to get their normal form.
    unshare -n sh -c 'nft -f "$1" && nft list table inet filter' sh \
        "$WANT/rootfs/etc/nftables.nft" > "$tmp/nft" || fail "invalid nftables rules"
    grep -q '^[[:space:]]*tcp dport 22 accept$' "$tmp/nft" || fail "firewall must allow SSH"
fi

### Remaining files, and the runtime state they control ######################

ssh_changed=0 sysctl_changed=0 cron_changed=0
for f in $(cd "$WANT/rootfs" && find * -type f -o -type l | sort); do
    if sync_file "$f"; then
        case $f in
            etc/ssh/*) ssh_changed=1 ;;
            etc/sysctl.d/*) sysctl_changed=1 ;;
            etc/crontabs/*) cron_changed=1 ;;
        esac
    fi
done

# -L: a link in home/ is installed as a copy, so two places can share one source.
for f in $(cd "$WANT/home" && find -L . -type f | sed 's|^\./||' | sort); do sync_home "$f"; done

if [ "$ssh_changed" = 1 ]; then
    sshd -t
    rc-service --ifstarted sshd reload
fi
if [ "$sysctl_changed" = 1 ]; then rc-service sysctl restart; fi
if [ "$cron_changed" = 1 ]; then rc-service --ifstarted crond restart; fi

if has nft; then
    nft list table inet filter > "$tmp/nft.now" 2>/dev/null || :
    if ! cmp -s "$tmp/nft" "$tmp/nft.now"; then
        diff -u "$tmp/nft.now" "$tmp/nft" || :
        if change "active firewall rules"; then nft -f /etc/nftables.nft; fi
    fi
fi

### Services #################################################################

for e in $(comm -23 "$tmp/services" "$tmp/services.now"); do
    if change "enable service $e"; then rc-update add "${e#*/}" "${e%%/*}"; fi
done
for s in $(sed -n -e 's|^boot/||p' -e 's|^default/||p' "$tmp/services"); do
    rc-service "$s" status >/dev/null 2>&1 && continue
    if change "start service $s"; then rc-service "$s" start; fi
done

### Result ###################################################################

if [ "$DRIFT" = 0 ]; then
    echo "In sync: no changes."
elif [ "$CHECK" = 1 ]; then
    echo "Drift found: 'make apply' would make the changes marked with *."
    exit 2
else
    "$ROOT/scripts/apply.sh" --check || fail "host did not converge"
    echo "Applied. Test a new SSH login before closing this session."
fi
