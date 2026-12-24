#!/bin/sh
# Combine the layers of one machine into DEST: packages, services, required, rootfs/ and home/.
#   merge.sh ROLE HOST DEST
# The layers are common/, what roles/ROLE includes, roles/ROLE itself, and hosts/HOST if there
# is one. Changes nothing but DEST, an empty directory: `make check` runs it for every role and
# host, apply.sh for this machine.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ $# -eq 3 ] || { sed -n '3p' "$0" >&2; exit 1; }
role=$1 host=$2 dest=$3
fail() { echo "Error: $role${host:+ $host}: $*" >&2; exit 1; }
# The first word of each line of a list file, without comments and blank lines.
entries() { sed 's/#.*//' "$1" | awk 'NF { print $1 }'; }

layers() { # role: what it includes, then itself
    [ -d "$ROOT/roles/$1" ] || fail "there is no roles/$1"
    if [ -f "$ROOT/roles/$1/includes" ]; then
        for inc in $(entries "$ROOT/roles/$1/includes"); do (layers "$inc") || return 1; done
    fi
    echo "roles/$1"
}

[ -n "$role" ] || fail "no role given"
all=$(layers "$role") || exit 1
all="common $all"
if [ -n "$host" ] && [ -d "$ROOT/hosts/$host" ]; then
    want=$(cat "$ROOT/hosts/$host/role") || fail "hosts/$host/role is missing"
    [ "$want" = "$role" ] || fail "hosts/$host/role says $want, not $role"
    all="$all hosts/$host"
fi

for l in packages services required; do
    for layer in $all; do
        if [ -f "$ROOT/$layer/$l" ]; then entries "$ROOT/$layer/$l"; fi
    done | sort -u > "$dest/$l"
done

for d in rootfs home; do
    mkdir "$dest/$d"
    for layer in $all; do
        from=$ROOT/$layer/$d
        [ -d "$from" ] || continue
        # A file has one source: there are no overrides.
        (cd "$from" && find . ! -type d) | while read -r f; do
            if [ -e "$dest/$d/$f" ] || [ -L "$dest/$d/$f" ]; then
                fail "$layer/$d/${f#./} is also in an earlier layer"
            fi
        done
        cp -a "$from/." "$dest/$d/"
    done
done

while read -r r; do
    cat "$dest/packages" "$dest/services" | grep -Fqx -- "$r" ||
        fail "packages or services must contain $r"
done < "$dest/required"
