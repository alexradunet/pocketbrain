#!/bin/sh
# Try the current commit on one host before it goes to main, which is every host.
#   try.sh HOST        push it to the branch try-HOST, which only fleet-pull on HOST follows
#   try.sh --end HOST  delete that branch: HOST goes back to main
# The trial also ends when main moves on. Push this commit to main to keep it.
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fail() { echo "Error: $*" >&2; exit 1; }
end=0
if [ "${1:-}" = --end ]; then end=1; shift; fi
[ $# -eq 1 ] && [ -n "$1" ] || fail "which host? As in: make try HOST=laptop"
host=$1 branch=try-$1
cd "$ROOT"
case $host in */* | .*) fail "not a host: $host" ;; esac

if [ "$end" = 1 ]; then
    git push origin --delete "refs/heads/$branch"
    echo "$host goes back to main at its next fleet-pull, within 15 minutes."
    exit
fi

scripts/merge.sh --hosts | grep -Fqx -- "$host" || fail "there is no host $host in the file fleet"
[ -z "$(git status --porcelain)" ] || fail "commit first: only what is committed can be tried"
git fetch -q origin main
[ "$(git rev-parse HEAD)" != "$(git rev-parse FETCH_HEAD)" ] || fail "this commit is main already"
git merge-base --is-ancestor FETCH_HEAD HEAD || fail "main has commits that are not here: git pull --rebase first"
scripts/diff.sh FETCH_HEAD "$host"
echo
# Forced: a second try replaces the first.
git push origin "+HEAD:refs/heads/$branch"
echo "$host applies it within 15 minutes, or now with 'sudo fleet-pull' there. fleet-hosts on the server shows it."
echo "Keep it: git push origin HEAD:main. Drop it: make try-end HOST=$host"
