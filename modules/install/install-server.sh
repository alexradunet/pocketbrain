# Replace the server's system by NixOS, over SSH, and keep its home directory, host keys and WireGuard. A fresh
# Debian, where the login is not @user@, has no home directory to keep.
#   install-server [SSH-HOST]      default: server, as ~/.ssh/config.d/server names it
host=${1:-server}
key=$HOME/.ssh/id_ed25519
disk=@serverDevice@
fail() { echo "install-server: $*" >&2; exit 1; }
# shellcheck disable=SC2029
s() { ssh -n -o BatchMode=yes "$host" "$@"; }

address=$(ssh -G "$host" | sed -n 's/^hostname //p')
login=$(ssh -G "$host" | sed -n 's/^user //p')
port=$(ssh -G "$host" | sed -n 's/^port //p')

echo "Looking at $host ..."
s true || fail "cannot log in to $host"
s 'sudo -n true' || fail "sudo asks for a password on $host"
s '[ ! -d /sys/firmware/efi ]' || fail "$host does not boot by BIOS"
# The disk to erase must be the one its system is on now.
s "lsblk -no MOUNTPOINT $disk | grep -qx /" || fail "the system of $host is not on $disk (modules/hosts/server.nix)"
# The new system lets in only the keys in the repository.
[ -f "$key.pub" ] || fail "there is no $key.pub"
printf '%s\n' '@loginKeys@' | grep -Fq "$(cut -d' ' -f2 "$key.pub")" ||
    fail "$key.pub is not in fleet.keys.login (modules/ssh.nix): you could not log in afterwards"

s "lsblk -o NAME,SIZE,FSTYPE,MOUNTPOINT $disk; echo; ls -A"
echo
keep="SSH host keys and /etc/wireguard"
if [ "$login" = "@user@" ]; then keep="home directory, $keep"; fi
echo "$login@$address: everything on $disk will be erased. First its $keep"
echo "are copied to this machine, and they are put back. Nothing else is."
read -rp "Type ERASE to go on: " answer
[ "$answer" = ERASE ] || fail "nothing was changed"

umask 077
backup=$HOME/server-backup-$(date +%Y%m%d-%H%M%S)
root=$backup/root
mkdir -p "$root/home/@user@"
echo "Copying to $backup ..."
# No sync may land in Vault.git after the copy.
s 'sudo -n systemctl stop "vault-sync*.timer" "vault-sync*.service"' || true
s 'cd / && set -- etc/ssh/ssh_host_*; if sudo -n test -d etc/wireguard; then set -- "$@" etc/wireguard; fi
    sudo -n tar -czf - "$@"' > "$backup/etc.tar.gz"
tar -xzf "$backup/etc.tar.gz" -C "$root"
if [ "$login" = "@user@" ]; then
    s 'tar -czf - --exclude=./.cache .' > "$backup/home.tar.gz"
    tar -xzf "$backup/home.tar.gz" -C "$root/home/@user@" @leaveOut@
    [ -f "$root/home/@user@/Vault.git/HEAD" ] || fail "the copy has no Vault.git; nothing was erased"
    # Debian's SSH accepts files that a group can write to; NixOS's does not.
    chmod -R go-w "$root/home/@user@/.ssh"
fi
if [ ! -e "$root/home/@user@/@checkout@" ]; then
    git clone -q "https://github.com/@repo@.git" "$root/home/@user@/@checkout@"
    # Pushing takes the server's deploy key (README.md, Keys).
    git -C "$root/home/@user@/@checkout@" remote set-url --push origin "github-fleet:@repo@.git"
fi
# These become the new system's directories, with these modes.
chmod 755 "$root" "$root/home" "$root/etc" "$root/etc/ssh"
chmod 644 "$root"/etc/ssh/ssh_host_*.pub
[ -f "$root/etc/ssh/ssh_host_ed25519_key" ] || fail "the copy has no SSH host key; nothing was erased"
echo "Copied: $(du -sh "$root" | cut -f1)."

# Built already, with this script: a system that does not build stops before the server is touched.
nixos-anywhere --store-paths @serverDisk@ @serverSystem@ --target-host "$login@$address" -i "$key" \
    --ssh-port "$port" --post-kexec-ssh-port "$port" \
    --extra-files "$root" --chown /home/@user@ 1000:100

echo
echo "The server restarts. In a minute or two: ssh $host fleet-status"
echo "When all is well, delete $backup: it holds the server's keys."
