# Read by every login shell of Termux.
export EDITOR=hx VISUAL=hx
# One ssh-agent for all of Termux: the key's passphrase is asked once, until Termux ends.
export SSH_AUTH_SOCK="$HOME/.ssh/agent"
ssh-add -l >/dev/null 2>&1 || [ $? -ne 2 ] || { rm -f "$SSH_AUTH_SOCK"; ssh-agent -a "$SSH_AUTH_SOCK" >/dev/null; }
setsid vault-watch >/dev/null 2>&1 </dev/null &
fleet_inbox=$(inbox --count)
[ -z "$fleet_inbox" ] || echo "inbox: $fleet_inbox unread"
unset fleet_inbox
