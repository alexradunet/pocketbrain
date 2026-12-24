#!/bin/sh
# Combine common/ and hosts/HOST/ into DEST: world, services, rootfs/ and home/.
# Changes nothing else. `make check` runs it for every host, apply.sh for this one.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
host=${1:-} dest=${2:-}
fail() { echo "Error: $host: $*" >&2; exit 1; }
# Print a list file without comments or blank lines, fields joined by "/".
entries() { sed 's/#.*//' "$@" | awk 'NF { $1 = $1; gsub(" ", "/"); print }' | sort -u; }

[ -n "$host" ] && [ -d "$ROOT/hosts/$host" ] || fail "no such machine: there is no hosts/$host"
[ "$(cat "$ROOT/hosts/$host/rootfs/etc/hostname")" = "$host" ] ||
    fail "hosts/$host/rootfs/etc/hostname must say $host"

for l in world services; do
    entries "$ROOT/common/$l" "$ROOT/hosts/$host/$l" > "$dest/$l"
done
for d in rootfs home; do
    mkdir "$dest/$d"
    for from in "$ROOT/common/$d" "$ROOT/hosts/$host/$d"; do
        [ -d "$from" ] || continue
        # A file has one source: common/ or the host, never both.
        (cd "$from" && find . ! -type d) | while read -r f; do
            if [ -e "$dest/$d/$f" ] || [ -L "$dest/$d/$f" ]; then
                fail "$d/${f#./} is in both common/ and hosts/$host/"
            fi
        done
        cp -a "$from/." "$dest/$d/"
    done
done

sed 's/[@<>=~].*//' "$dest/world" > "$dest/required"
cat "$dest/services" >> "$dest/required"
[ -s "$ROOT/hosts/$host/required" ] || fail "hosts/$host/required is missing or empty"
for r in $(entries "$ROOT/hosts/$host/required"); do
    grep -Fqx "$r" "$dest/required" || fail "world or services must contain $r"
done
