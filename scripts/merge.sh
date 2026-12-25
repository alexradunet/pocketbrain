#!/bin/sh
# Combine the layers of one machine into DEST: packages, unwanted, services, required, rootfs/ and
# home/.
#   merge.sh HOST DEST
#   merge.sh --hosts      check the file `fleet`, and list its hosts
# The layers are common/, those of layers/ that `fleet` gives the host, and hosts/HOST itself. Changes
# nothing but DEST, an empty directory: `make check` runs it for every host, apply.sh for this one.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
case $#:${1:-} in 1:--hosts | 2:*) ;; *) sed -n '4,5p' "$0" >&2; exit 1 ;; esac
host=$1 dest=${2:-}
fail() { echo "Error: $host: $*" >&2; exit 1; }
# The first word of each line of a list file, without comments and blank lines.
entries() { sed 's/#.*//' "$1" | awk 'NF { print $1 }'; }

# The file `fleet` as lines "HOST LAYER...", or what is wrong with it.
hosts=$(sed 's/#.*//' "$ROOT/fleet" | awk '
    function bad(why) { print "Error: fleet, line " NR ": " why > "/dev/stderr"; failed = 1; exit 1 }
    !NF { next }
    $1 == "host" {
        if (NF != 2 || $2 !~ /^[a-z0-9][a-z0-9-]*$/) bad("expected: host NAME")
        if ($2 in uses) bad("host " $2 " is there twice")
        h = $2; uses[h] = ""; order[++n] = h; next
    }
    $1 == "use" {
        if (h == "") bad("use comes after a host")
        if (NF < 2) bad("use what?")
        for (i = 2; i <= NF; i++) {
            if ($i !~ /^[a-z0-9][a-z0-9-]*$/) bad("not the name of a layer: " $i)
            if (index(uses[h] " ", " " $i " ")) bad(h " uses " $i " twice")
            uses[h] = uses[h] " " $i
        }
        next
    }
    { bad("neither host nor use: " $1) }
    END { if (!failed) for (i = 1; i <= n; i++) print order[i] uses[order[i]] }') || exit 1
[ -n "$hosts" ] || { echo "Error: fleet names no host" >&2; exit 1; }

if [ "$host" = --hosts ]; then
    for d in "$ROOT"/hosts/*/; do
        d=$(basename "$d")
        echo "$hosts" | grep -Eq "^$d( |\$)" || { echo "Error: hosts/$d is not in the file fleet" >&2; exit 1; }
    done
    echo "$hosts" | cut -d' ' -f1
    exit
fi

line=$(echo "$hosts" | awk -v h="$host" '$1 == h')
[ -n "$line" ] || fail "not in the file fleet, which has: $(echo "$hosts" | cut -d' ' -f1 | xargs)"
all=common
for l in ${line#"$host"}; do
    [ -d "$ROOT/layers/$l" ] || fail "there is no layers/$l"
    all="$all layers/$l"
done
# A host may need nothing of its own.
if [ -d "$ROOT/hosts/$host" ]; then all="$all hosts/$host"; fi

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
