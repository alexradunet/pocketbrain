# Alex's SSH logins land in the tmux session `main`, created if missing. Ctrl+b s switches to
# another session. Detaching closes the connection; if tmux fails, the plain shell follows.
# For a login without tmux: ssh -t balaur sh
if [ -n "${SSH_TTY:-}" ] && [ -z "${TMUX:-}" ] && [ -t 0 ] && [ "$(id -un)" = alex ]; then
    tmux new-session -A -s main && exit
fi
