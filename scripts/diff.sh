#!/bin/sh
# What the files here would change on every host, compared with a commit. Needs no root and touches no machine.
#   diff.sh [COMMIT [HOST...]]
# COMMIT is otherwise where this branch left origin/main. It compares desired states, each merged by its
# own merge.sh: how a machine differs from the repo is for `make plan` there.
set -eu
export LC_ALL=C
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fail() { echo "Error: $*" >&2; exit 1; }
base=${1:-$(git -C "$ROOT" merge-base origin/main HEAD)} || fail "there is no origin/main to compare with"
[ $# -eq 0 ] || shift
base=$(git -C "$ROOT" rev-parse -q --verify "$base^{commit}") || fail "there is no such commit"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
trap 'exit 1' HUP INT TERM
mkdir "$tmp/src" "$tmp/old" "$tmp/new"
git -C "$ROOT" archive -o "$tmp/src.tar" "$base"
tar -xf "$tmp/src.tar" -C "$tmp/src"

git -C "$ROOT" --no-pager log -1 --format='Compared with %h "%s":' "$base"
new=$("$ROOT/scripts/merge.sh" --hosts) || exit 1
# Before the file `fleet`, a host was a directory in hosts/.
if [ -f "$tmp/src/fleet" ]; then old=$("$tmp/src/scripts/merge.sh" --hosts) || exit 1; else old=$(ls "$tmp/src/hosts"); fi
listed() { echo "$2" | grep -Fqx -- "$1"; }
[ $# -gt 0 ] || set -- $(printf '%s\n' "$new" "$old" | awk '!seen[$0]++')
for h; do
    if [ -t 1 ]; then printf '\n\033[1;35m## %s\033[0m\n' "$h"; else printf '\n## %s\n' "$h"; fi
    listed "$h" "$new" || { listed "$h" "$old" || fail "there is no host $h"; echo "removed"; continue; }
    mkdir "$tmp/old/$h" "$tmp/new/$h"
    "$ROOT/scripts/merge.sh" "$h" "$tmp/new/$h"
    listed "$h" "$old" || { echo "a new host"; continue; }
    "$tmp/src/scripts/merge.sh" "$h" "$tmp/old/$h"
    rc=0
    (cd "$tmp" && git --no-pager diff --no-index --src-prefix= --dst-prefix= "old/$h" "new/$h") || rc=$?
    case $rc in 0) echo "no change" ;; 1) ;; *) fail "cannot compare $h" ;; esac
done

# How a state is applied is not part of it.
scripts=$(git -C "$ROOT" diff --name-only "$base" -- scripts/apply.sh | xargs)
[ -z "$scripts" ] || printf '\nAlso changed, for every host: %s\n' "$scripts"
