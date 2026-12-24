# SSH logins land in the tmux session `main`, created if missing. Ctrl+b s switches to
# another session. Detaching closes the connection; if tmux fails, the plain shell follows.
# For a login without tmux: ssh -t HOST sh
if [ -n "${SSH_TTY:-}" ] && [ -z "${TMUX:-}" ] && [ -t 0 ] && [ "$(id -u)" -ge 1000 ]; then
    tmux new-session -A -s main && exit
fi
