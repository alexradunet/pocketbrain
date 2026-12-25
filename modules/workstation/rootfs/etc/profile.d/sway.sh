# A login on the first console becomes Sway. exec: when Sway ends, by Super+Shift+e or by a crash,
# the console is back at the login prompt, never at a shell that is already logged in behind a
# locked screen. Sway's errors are in ~/.sway.log. For a login without it, use another console:
# Ctrl+Alt+F2.
if [ "$(id -u)" -ge 1000 ] && [ "$(tty)" = /dev/tty1 ] && [ -z "${WAYLAND_DISPLAY:-}" ] &&
    command -v sway >/dev/null; then
    export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway
    exec sway 2>"$HOME/.sway.log"
fi
