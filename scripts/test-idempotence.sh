#!/bin/sh
# Introduce harmless drift of every kind, then prove one apply repairs it all.
# Needs network access (installs and removes the small package `tree`).
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
[ "$(id -u)" -eq 0 ] || exec sudo "$ROOT/scripts/test-idempotence.sh"
apply=$ROOT/scripts/apply.sh
. /etc/fleet.conf
helix=$(getent passwd "$FLEET_USER" | cut -d: -f6)/.config/helix/config.toml

"$apply" --check || { echo "Run 'make apply' first." >&2; exit 1; }
trap '"$apply" >/dev/null || echo "Restore failed; run make apply" >&2' EXIT

chmod 600 /etc/tmux.conf                         # file mode
echo '# drift' >> /etc/profile.d/editor.sh       # file content
rm /etc/localtime                                # missing symlink
echo '# drift' >> "$helix"                       # user file
apt-get -q -y install tree >/dev/null            # unlisted package
echo '# drift' > /etc/profile.d/fleet-removed.sh   # file whose source was removed
echo /etc/profile.d/fleet-removed.sh >> /var/lib/fleet/files
set -- 'file /etc/tmux.conf' 'file /etc/profile.d/editor.sh' 'file /etc/localtime' "file $helix" \
    'remove packages: tree' 'remove file /etc/profile.d/fleet-removed.sh'
if [ -d /run/systemd/system ]; then              # not in proot
    echo fleet-check@nobody.timer >> /var/lib/fleet/services  # service whose line was removed
    systemctl -q enable --now fleet-check@nobody.timer
    systemctl -q disable systemd-timesyncd       # disabled service
    systemctl stop systemd-timesyncd             # stopped service
    nft add chain inet filter drift_test         # runtime firewall
    set -- "$@" 'disable service fleet-check@nobody.timer' 'enable service systemd-timesyncd.service' 'start service systemd-timesyncd.service' \
        'active firewall rules'
fi

plan=$("$apply" --check) && { echo "FAIL: drift not detected" >&2; exit 1; }
for want; do
    echo "$plan" | grep -Fqx "* $want" || { echo "FAIL: not detected: $want" >&2; exit 1; }
done

"$apply"
"$apply" | grep -Fqx 'In sync: no changes.' || { echo "FAIL: second apply was not a no-op" >&2; exit 1; }
if command -v tree >/dev/null || systemctl is-active -q fleet-check@nobody.timer 2>/dev/null ||
    [ -e /etc/profile.d/fleet-removed.sh ]; then
    echo "FAIL: the unlisted package, service or file is still there" >&2; exit 1; fi
echo "PASS: all drift repaired; second apply was a no-op."
