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
[ $# -gt 0 ] || set -- $(ls "$tmp/src/hosts" "$ROOT/hosts" | grep -v -e ':$' -e '^$' | sort -u)
for h; do
    if [ -t 1 ]; then printf '\n\033[1;35m## %s\033[0m\n' "$h"; else printf '\n## %s\n' "$h"; fi
    [ -d "$ROOT/hosts/$h" ] || { [ -d "$tmp/src/hosts/$h" ] || fail "there is no hosts/$h"; echo "removed"; continue; }
    mkdir "$tmp/old/$h" "$tmp/new/$h"
    "$ROOT/scripts/merge.sh" "$h" "$tmp/new/$h"
    [ -d "$tmp/src/hosts/$h" ] || { echo "a new host"; continue; }
    "$tmp/src/scripts/merge.sh" "$h" "$tmp/old/$h"
    rc=0
    (cd "$tmp" && git --no-pager diff --no-index --src-prefix= --dst-prefix= "old/$h" "new/$h") || rc=$?
    case $rc in 0) echo "no change" ;; 1) ;; *) fail "cannot compare $h" ;; esac
done

# How a state is applied is not part of it.
scripts=$(git -C "$ROOT" diff --name-only "$base" -- scripts/apply.sh | xargs)
[ -z "$scripts" ] || printf '\nAlso changed, for every host: %s\n' "$scripts"
