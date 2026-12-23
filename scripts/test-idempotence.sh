#!/bin/sh
# Introduce harmless drift of every kind, then prove one apply repairs it all.
# Needs network access (installs and removes the small package `tree`).
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ "$(id -u)" -eq 0 ] || exec doas -n "$ROOT/scripts/test-idempotence.sh"
apply=$ROOT/scripts/apply.sh

"$apply" --check || { echo "Run 'make apply' first." >&2; exit 1; }
trap '"$apply" >/dev/null || echo "Restore failed; run make apply" >&2' EXIT

chmod 600 /etc/hostname                          # file mode
echo '# drift' >> /etc/hosts                     # file content
rm /etc/localtime                                # missing symlink
echo '# drift' >> /home/alex/.config/helix/config.toml  # user file
apk add -q -U tree                               # unlisted package
rc-update -q add local default                   # unlisted service
rc-update -q del hostname boot                   # disabled service
rc-service -q crond stop                         # stopped service
nft add chain inet filter drift_test             # runtime firewall

plan=$("$apply" --check) && { echo "FAIL: drift not detected" >&2; exit 1; }
for want in 'file /etc/hostname' 'file /etc/hosts' 'file /etc/localtime' 'file /home/alex/.config/helix/config.toml' \
    'remove packages: tree' 'disable service default/local' \
    'enable service boot/hostname' 'start service crond' 'active firewall rules'
do
    echo "$plan" | grep -Fqx "* $want" || { echo "FAIL: not detected: $want" >&2; exit 1; }
done

"$apply"
"$apply" | grep -Fqx 'In sync: no changes.' || { echo "FAIL: second apply was not a no-op" >&2; exit 1; }
echo "PASS: all drift repaired; second apply was a no-op."
