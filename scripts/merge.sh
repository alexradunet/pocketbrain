#!/bin/sh
# Combine the layers of one machine into DEST: packages, unwanted, services, required, rootfs/ and
# home/.
#   merge.sh HOST DEST
# The layers are common/, what hosts/HOST includes from layers/, and hosts/HOST itself. Changes
# nothing but DEST, an empty directory: `make check` runs it for every host, apply.sh for this one.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ $# -eq 2 ] || { sed -n '3p' "$0" >&2; exit 1; }
host=$1 dest=$2
fail() { echo "Error: $host: $*" >&2; exit 1; }
# The first word of each line of a list file, without comments and blank lines.
entries() { sed 's/#.*//' "$1" | awk 'NF { print $1 }'; }

expand() { # layer: what it includes, then itself
    [ -d "$ROOT/$1" ] || fail "there is no $1"
    if [ -f "$ROOT/$1/includes" ]; then
        for inc in $(entries "$ROOT/$1/includes"); do (expand "layers/$inc") || return 1; done
    fi
    echo "$1"
}
all=$(expand "hosts/$host") || exit 1
# A layer included twice, by the host and by another layer say, counts once.
all="common $(echo "$all" | awk '!seen[$0]++')"

for l in packages unwanted services required; do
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

both=$(comm -12 "$dest/packages" "$dest/unwanted" | xargs)
[ -z "$both" ] || fail "both wanted and unwanted: $both"
