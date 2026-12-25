# The Debian image sets no locale; tmux and Helix need UTF-8.
export LANG=${LANG:-C.UTF-8}
# There is no systemd in proot: each session brings what runs the scheduled jobs. The variable
# keeps the shells inside the session, such as tmux's, from starting it again.
if [ -z "${FLEET_TIMERS:-}" ] && [ "$(id -u)" -ne 0 ]; then
    export FLEET_TIMERS=1
    setsid -f /usr/local/bin/fleet-timers "$$" </dev/null >/dev/null 2>&1
fi
