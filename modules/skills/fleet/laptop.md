# The laptop

Alex's own computer, with niri: the screen in front of Alex. Nobody logs in to it over SSH; it connects out to the server.

- **You cannot use root here.** `sudo` asks for Alex's password: never ask for it or handle it. Say exactly what to run
  and why, and ask Alex to run it in a terminal (`fleet-panes` can put it there without Enter). Then read the result.
- Ask first before anything that touches the firewall, the network or `~/.ssh`.
- Only here: `foot` (the terminal), `term` (opens one in a zmx session, here or on the server), `nmgui`, `nmtui` and `nmcli` (Wi-Fi), `blueman-manager` and `bluetoothctl` (Bluetooth), `wpctl` and `volume` (sound),
  `brightnessctl`, `grim` and `slurp` (screenshots), `wtype` and `wlrctl` (keyboard and mouse), LibreWolf.

## Where to look

- **Wi-Fi**: `nmcli device`, `nmcli connection show --active`
- **Bluetooth**: `bluetoothctl show`, `bluetoothctl devices Connected`
- **sound**: `wpctl status`, `systemctl --user status pipewire wireplumber`
- **niri**: `niri msg outputs`, `journalctl --user -u niri -u waybar -u swayidle`; its config is `modules/niri/niri.kdl`

## Using the screen

Alex sits in front of it: say what you will do first, and do not type while Alex does. Without a working `NIRI_SOCKET` (as in an old
zmx session), take it and `WAYLAND_DISPLAY` from `systemctl --user show-environment`.

- **Read**: `niri msg --json windows` (ids, titles, programs), `focused-window`, `workspaces`, `outputs`; `event-stream`
  follows what happens.
- **See**: `niri msg action screenshot-window --id ID --path /tmp/window.png`, or `grim /tmp/screen.png` for everything.
- **Act**: `niri msg action focus-window --id ID`, `close-window --id ID`, `spawn -- PROGRAM`; `niri msg action` lists all.
- **Type**: `wtype TEXT`, `wtype -k Return`, `wtype -M ctrl l -m ctrl`. It goes to the focused window: focus it and check first.
- **Mouse**: `wlrctl pointer move DX DY` (from where it is), `wlrctl pointer click left`.
