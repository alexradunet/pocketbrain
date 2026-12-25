# barec's API key, the same on every machine: ~/Vault/.barec/env/NAME holds the value of the variable NAME,
# and vault-sync carries it (README: barec). Only names that end in _API_KEY are taken, and the file is
# read, never run: what a machine pushes to the vault cannot set PATH or run a command here.
for _barec in "$HOME"/Vault/.barec/env/*_API_KEY; do
    [ -f "$_barec" ] || continue
    case ${_barec##*/} in *[!A-Z0-9_]* | [0-9]*) continue ;; esac
    export "${_barec##*/}=$(cat "$_barec")"
done
unset _barec
