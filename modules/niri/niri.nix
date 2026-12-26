# niri, a scrolling window manager, with its bar, launcher, lock and terminal. Its keys: niri.kdl
{
  nixos.pc =
    { pkgs, ... }:
    {
      programs.niri = {
        enable = true;
        useNautilus = false; # GTK's own file chooser does
      };
      services.gnome.gnome-keyring.enable = false; # nothing here keeps secrets in it
      environment.systemPackages = with pkgs; [
        brightnessctl
        grim
        playerctl
        pulseaudio # pactl, for `volume`
        slurp
        swaylock
        wl-clipboard
        wlrctl # the mouse, for agents
        wtype # the keyboard, for agents
        xwayland-satellite # niri starts it when an X11 program needs it
        (writeScriptBin "volume" (builtins.readFile ./volume))
      ];

      # A login on the first console becomes niri. exec: when niri ends, also by a crash, the console is back at
      # the login prompt, never at a shell behind a locked screen. -l: this is a login shell already; without it
      # niri-session starts another, which comes here again. For a login without niri, use another console:
      # Ctrl+Alt+F2.
      environment.loginShellInit = ''
        if [ "$(id -u)" -ge 1000 ] && [ "$(tty)" = /dev/tty1 ] && [ -z "''${WAYLAND_DISPLAY:-}" ]; then
          exec niri-session -l
        fi
      '';
    };

  home.pc =
    { lib, pkgs, ... }:
    let
      lock = "${lib.getExe pkgs.swaylock} -f -c 1e1e2e";
    in
    {
      # Checked when it is built: niri would start with its defaults if there were a mistake in it.
      xdg.configFile."niri/config.kdl".source = pkgs.runCommand "niri.kdl" { } ''
        ${lib.getExe pkgs.niri} validate -c ${./niri.kdl}
        cp ${./niri.kdl} $out
      '';

      # The bar and the idle timer start and stop with niri.
      wayland.systemd.target = "niri.service";

      programs.waybar = {
        enable = true;
        systemd.enable = true;
        style = ./waybar.css;
        settings.main = {
          layer = "top";
          position = "top";
          modules-left = [ "niri/workspaces" ];
          modules-center = [ "niri/window" ];
          modules-right = [
            "custom/inbox"
            "network"
            "bluetooth"
            "pulseaudio"
            "battery"
            "tray"
            "clock"
          ];
          "niri/window".max-length = 80;
          # Notes that wait; nothing when there are none.
          "custom/inbox" = {
            exec = "/run/current-system/sw/bin/inbox --count";
            interval = 60;
            format = "<span size='larger'>󰚇</span> {}";
          };
          # Click for the networks. Without one the icon stays, to click on.
          network = {
            format = "<span size='larger'>󰤮</span>";
            format-ethernet = "<span color='#89b4fa' size='larger'>󰈀</span>";
            format-wifi = "<span color='#89b4fa' size='larger'>{icon}</span> {essid}";
            format-icons = [
              "󰤯"
              "󰤟"
              "󰤢"
              "󰤥"
              "󰤨"
            ];
            tooltip-format-wifi = "{essid} {signalStrength}%";
            on-click = "nmgui";
          };
          # Click for the devices.
          bluetooth = {
            format = "<span color='#89b4fa' size='larger'>󰂯</span>";
            format-connected = "<span color='#89b4fa' size='larger'>󰂱</span> {device_alias}";
            format-off = "<span size='larger'>󰂲</span>";
            format-disabled = "<span size='larger'>󰂲</span>";
            format-no-controller = "";
            tooltip-format-connected = "{device_enumerate}";
            on-click = "blueman-manager";
          };
          # The icon is the output: speakers, headphones or monitor; its name is in the tooltip.
          # Click for the next output, right click to mute, wheel for louder and quieter.
          pulseaudio = {
            format = "<span color='#f5c2e7' size='larger'>{icon}</span> {volume}%";
            format-muted = "<span size='larger'>{icon}</span> muted";
            format-icons.headphone = "󰋋";
            format-icons.hdmi = "󰍹";
            format-icons.default = [
              "󰕿"
              "󰖀"
              "󰕾"
            ];
            on-click = "volume next";
            on-click-right = "volume mute";
            on-scroll-up = "volume up";
            on-scroll-down = "volume down";
          };
          battery = {
            format = "<span color='#a6e3a1' size='larger'>{icon}</span> {capacity}%";
            format-critical = "<span size='larger'>{icon}</span> {capacity}%";
            format-charging = "<span color='#a6e3a1' size='larger'>󰂄</span> {capacity}%";
            format-icons = [
              "󰁺"
              "󰁻"
              "󰁼"
              "󰁽"
              "󰁾"
              "󰁿"
              "󰂀"
              "󰂁"
              "󰂂"
              "󰁹"
            ];
            states.critical = 15;
          };
          clock.format = "<span color='#fab387' size='larger'>󰃭</span> {:%a %d %b  <span color='#fab387' size='larger'>󰥔</span> %H:%M}";
        };
      };

      # Lock after 5 minutes and before sleep; screen off after 10. Any key or the mouse turns it on again.
      services.swayidle = {
        enable = true;
        timeouts = [
          {
            timeout = 300;
            command = lock;
          }
          {
            timeout = 600;
            command = "${lib.getExe pkgs.niri} msg action power-off-monitors";
          }
        ];
        events.before-sleep = lock;
      };

      programs.fuzzel = {
        enable = true;
        settings = {
          main = {
            font = "JetBrainsMono Nerd Font:size=12";
            terminal = "foot";
          };
          border = {
            width = 2;
            radius = 10;
          };
          colors = {
            background = "1e1e2eff";
            text = "cdd6f4ff";
            prompt = "cba6f7ff";
            input = "cdd6f4ff";
            match = "cba6f7ff";
            selection = "313244ff";
            selection-text = "cdd6f4ff";
            selection-match = "cba6f7ff";
            border = "cba6f7ff";
          };
        };
      };

      programs.foot = {
        enable = true;
        settings.main = {
          include = "${pkgs.foot.themes}/share/foot/themes/catppuccin-mocha";
          font = "JetBrainsMono Nerd Font:size=11";
          pad = "8x8";
          selection-target = "both"; # what the mouse selects is copied, for Ctrl+v too
        };
      };
    };
}
