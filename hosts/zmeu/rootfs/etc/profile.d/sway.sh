# Alex's login on the first console starts Sway. Leaving Sway (Super+Shift+e) returns to the
# shell. For a login without it, use another console: Ctrl+Alt+F2.
if [ "$(id -un)" = alex ] && [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ]; then
    XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway dbus-run-session sway 2>"$HOME/.sway.log" ||
        echo "Sway stopped with an error: see ~/.sway.log"
fi
