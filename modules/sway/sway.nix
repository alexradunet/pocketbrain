# Sway, its bar and terminal. NixOS brings Sway's own companions: foot, wmenu, grim, swaylock, swayidle,
# brightnessctl, and the portals.
{
  nixos.pc =
    { pkgs, ... }:
    {
      programs.sway.enable = true;
      environment.systemPackages = with pkgs; [
        i3status
        playerctl
        pulseaudio # pactl, for `volume`
        slurp
        wl-clipboard
        (writeScriptBin "bar-status" (builtins.readFile ./bar-status))
        (writeScriptBin "volume" (builtins.readFile ./volume))
      ];

      # A login on the first console becomes Sway. exec: when Sway ends, also by a crash, the console is back at
      # the login prompt, never at a shell behind a locked screen. Sway's errors are in ~/.sway.log. For a login
      # without it, use another console: Ctrl+Alt+F2.
      environment.loginShellInit = ''
        if [ "$(id -u)" -ge 1000 ] && [ "$(tty)" = /dev/tty1 ] && [ -z "''${WAYLAND_DISPLAY:-}" ]; then
          export XDG_SESSION_TYPE=wayland XDG_CURRENT_DESKTOP=sway
          exec sway 2>"$HOME/.sway.log"
        fi
      '';
    };

  home.pc =
    { pkgs, ... }:
    {
      xdg.configFile = {
        "sway/config".source = ./sway.conf;
        "i3status/config".source = ./i3status.conf;
      };
      programs.foot = {
        enable = true;
        settings.main = {
          include = "${pkgs.foot.themes}/share/foot/themes/catppuccin-mocha";
          font = "JetBrainsMono Nerd Font:size=11";
          pad = "8x8";
        };
      };
    };
}
