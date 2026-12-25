# The server

Alex's OVHcloud VPS, reached over SSH, its terminals in zmx sessions. No screen. The laptop syncs `~/Vault` through `~/Vault.git` here, and
takes barec's settings from here.

- Root is `sudo -n COMMAND`, without a password. You run it yourself.
- Ask first before anything that could cut off SSH: sshd, the firewall, the network, `sudo`, the keys in
  `modules/ssh.nix`. If SSH breaks, only OVHcloud's console is left. After such a change, ask Alex to try a second login
  before closing this one.
- `~/Projects/barec` is barec's own source; the barec you run is the one Nix built, at the commit in `flake.lock`.
- Refused SSH logins from bots, hundreds a day, are normal.

## Where to look

- **login**: `journalctl -u sshd -n 30 --no-pager`
- **network**: `networkctl status`, `resolvectl status`, `sudo -n nft list ruleset`
