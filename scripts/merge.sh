#!/bin/sh
# Combine what one machine gets into DEST: packages, unwanted, services, required, rootfs/ and
# home/.
#   merge.sh HOST DEST
#   merge.sh --hosts      check the file `fleet`, and list its hosts
# That is common/, the modules/ that `fleet` gives the host, and hosts/HOST itself, each with its systemd/ part,
# which has the same shape, unless the host has no systemd. Changes
# nothing but DEST, an empty directory: `make check` runs it for every host, apply.sh for this one.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
case $#:${1:-} in 1:--hosts | 2:*) ;; *) sed -n '4,5p' "$0" >&2; exit 1 ;; esac
host=$1 dest=${2:-}
fail() { echo "Error: $host: $*" >&2; exit 1; }
# The first word of each line of a list file, without comments and blank lines.
entries() { sed 's/#.*//' "$1" | awk 'NF { print $1 }'; }

# The file `fleet` as lines "HOST SYSTEMD MODULE...", or what is wrong with it.
hosts=$(sed 's/#.*//' "$ROOT/fleet" | awk '
    function bad(why) { print "Error: fleet, line " NR ": " why > "/dev/stderr"; failed = 1; exit 1 }
    !NF { next }
    $1 == "all" { if (NF != 1 || n) bad("all stands alone, before the hosts"); h = "all"; next }
    $1 == "host" {
        if (NF != 2 || $2 == "all" || $2 !~ /^[a-z0-9][a-z0-9-]*$/) bad("expected: host NAME")
        if ($2 in uses) bad("host " $2 " is there twice")
        h = $2; uses[h] = uses["all"]; systemd[h] = "yes"; order[++n] = h; next
    }
    h == "" { bad($1 " comes after all or a host") }
    $1 == "use" {
        if (NF < 2) bad("use what?")
        for (i = 2; i <= NF; i++) {
            if ($i !~ /^[a-z0-9][a-z0-9-]*$/) bad("not the name of a module: " $i)
            if (index(uses[h] " ", " " $i " ")) bad(h " uses " $i " twice")
            uses[h] = uses[h] " " $i
        }
        next
    }
    $1 == "systemd" {
        if (h == "all" || NF != 2 || $2 !~ /^(yes|no)$/) bad("expected, for one host: systemd yes, or no")
        systemd[h] = $2; next
    }
    { bad("what is this: " $1) }
    END { if (!failed) for (i = 1; i <= n; i++) print order[i], systemd[order[i]] uses[order[i]] }') || exit 1
[ -n "$hosts" ] || { echo "Error: fleet names no host" >&2; exit 1; }

if [ "$host" = --hosts ]; then
    for d in "$ROOT"/hosts/*/; do
        d=$(basename "$d")
        echo "$hosts" | grep -Eq "^$d( |\$)" || { echo "Error: hosts/$d is not in the file fleet" >&2; exit 1; }
    done
    echo "$hosts" | cut -d' ' -f1
    exit
fi

set -- $(echo "$hosts" | awk -v h="$host" '$1 == h')
[ $# -gt 0 ] || fail "not in the file fleet, which has: $(echo "$hosts" | cut -d' ' -f1 | xargs)"
systemd=$2
shift 2
all=''
add() { # directory: itself, and its systemd/ part
    # A misspelt name would be left out without a word.
    odd=$(ls -A "$ROOT/$1" | grep -vxE 'packages|unwanted|services|required|rootfs|home|systemd' | xargs)
    [ -z "$odd" ] || fail "$1 has something apply does not know: $odd"
    all="$all $1"
    if [ "$systemd" = yes ] && [ -d "$ROOT/$1/systemd" ]; then all="$all $1/systemd"; fi
}
add common
for m; do
    [ -d "$ROOT/modules/$m" ] || fail "there is no modules/$m"
    add "modules/$m"
done
# A host may need nothing of its own.
if [ -d "$ROOT/hosts/$host" ]; then add "hosts/$host"; fi

for l in packages unwanted services required; do
    for part in $all; do
        if [ -f "$ROOT/$part/$l" ]; then entries "$ROOT/$part/$l"; fi
    done | sort -u > "$dest/$l"
done

for d in rootfs home; do
    mkdir "$dest/$d"
    for part in $all; do
        from=$ROOT/$part/$d
        [ -d "$from" ] || continue
        # A file has one source: there are no overrides.
        (cd "$from" && find . ! -type d) | while read -r f; do
            if [ -e "$dest/$d/$f" ] || [ -L "$dest/$d/$f" ]; then
                fail "$part/$d/${f#./} is also in an earlier part"
            fi
        done
        cp -a "$from/." "$dest/$d/"
    done
done

[ "$systemd" = yes ] || [ ! -s "$dest/services" ] ||
    fail "no systemd, but these services: $(xargs < "$dest/services") (move them to a systemd/ part)"

while read -r r; do
    cat "$dest/packages" "$dest/services" | grep -Fqx -- "$r" ||
        fail "packages or services must contain $r"
done < "$dest/required"

both=$(comm -12 "$dest/packages" "$dest/unwanted" | xargs)
[ -z "$both" ] || fail "both wanted and unwanted: $both"
