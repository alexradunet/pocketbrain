# Erase the laptop's disk and install NixOS on it. Run as root from the NixOS installer's USB stick, online:
#   install-laptop                 a new home directory
#   install-laptop HOME.tar.gz     with the old one in it (README: Install the laptop)
disk=/dev/nvme0n1
home=/mnt/home/@user@
archive=${1:-}
fail() { echo "install-laptop: $*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || fail "run it with sudo"
[ -d /sys/firmware/efi ] || fail "the stick was not started by UEFI"
[ "$(findmnt -no FSTYPE /)" = tmpfs ] || fail "this is not the installer's USB stick"
[ -b "$disk" ] || fail "there is no $disk"
if [ -n "$archive" ]; then
    archive=$(realpath "$archive")
    echo "Checking $archive ..."
    tar -tzf "$archive" > /dev/null || fail "$archive cannot be read"
    # Also when the disk is reached through its encryption.
    if lsblk -nso PATH "$(findmnt -nvo SOURCE -T "$archive")" 2>/dev/null | grep -qx "$disk"; then
        fail "$archive is on the disk to be erased"
    fi
fi

lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MODEL "$disk"
echo
echo "EVERYTHING on $disk will be erased."
if [ -z "$archive" ]; then echo "No archive was given: nothing of the old home directory comes back, SSH keys included."; fi
read -rp "Type ERASE to go on: " answer
[ "$answer" = ERASE ] || fail "nothing was changed"

echo "Choose the passphrase that unlocks the disk at every start."
@format@ --yes-wipe-all-disks

nixos-install --flake "@flake@#laptop" --no-root-password --no-channel-copy

mkdir -p "$home"
if [ -n "$archive" ]; then tar -xzf "$archive" -C "$home" --no-same-owner @leaveOut@; fi
if [ ! -e "$home/@checkout@" ]; then
    git clone -q "https://github.com/@repo@.git" "$home/@checkout@"
    git -C "$home/@checkout@" remote set-url --push origin "git@github.com:@repo@.git"
fi
chown -R 1000:100 "$home"
chmod 700 "$home"
# Debian's SSH accepts files that a group can write to; NixOS's does not.
if [ -d "$home/.ssh" ]; then chmod -R go-w "$home/.ssh"; fi

echo "Choose the password of @user@, for logging in and for sudo."
until nixos-enter --root /mnt -c 'passwd @user@'; do echo "Once more."; done

echo
echo "Done. Now: reboot, and take the stick out."
