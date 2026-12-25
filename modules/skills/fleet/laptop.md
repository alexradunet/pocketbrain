# The laptop

Alex's own computer, with Sway: the screen in front of Alex. Nobody logs in to it over SSH; it connects out to the server.

- **You cannot use root here.** `sudo` asks for Alex's password: never ask for it or handle it. Say exactly what to run
  and why, and ask Alex to run it in a pane (`fleet-panes` can put it there without Enter). Then read the result.
- Ask first before anything that touches the firewall, the network or `~/.ssh`.
- Only here: `foot` (the terminal), `nmtui` and `nmcli` (Wi-Fi), `bluetoothctl`, `wpctl` and `volume` (sound),
  `brightnessctl`, `grim` and `slurp` (screenshots), LibreWolf.

## Where to look

- **Wi-Fi**: `nmcli device`, `nmcli connection show --active`
- **Bluetooth**: `bluetoothctl show`, `bluetoothctl devices Connected`
- **sound**: `wpctl status`, `systemctl --user status pipewire wireplumber`
- **Sway**: `swaymsg -t get_outputs`, `~/.sway.log`; after a change to its config: `swaymsg reload`
