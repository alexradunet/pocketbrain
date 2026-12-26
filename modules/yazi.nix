# Yazi, the file manager, in the terminal everywhere. `y` starts it, and q leaves the shell in the folder it was in
# (Q does not). F1 shows its keys. Its colours are the terminal's. On the laptop, Super+e (niri.kdl).
{
  home.base.programs.yazi.enable = true;

  # Home Manager's own `y` needs it to manage ~/.bashrc, which nothing here does.
  nixos.base.programs.bash.interactiveShellInit = ''
    y() {
      local tmp cwd
      tmp=$(mktemp -t yazi-cwd.XXXXXX) || return
      command yazi "$@" --cwd-file="$tmp"
      cwd=$(cat -- "$tmp")
      rm -f -- "$tmp"
      if [ -n "$cwd" ] && [ "$cwd" != "$PWD" ]; then cd -- "$cwd"; fi
    }
  '';
}
