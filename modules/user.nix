{ config, ... }:
let
  inherit (config.fleet) user;
in
{
  nixos.base =
    { pkgs, ... }:
    {
      users.users.${user} = {
        isNormalUser = true;
        uid = 1000; # the installers hand over the home directory by number
        extraGroups = [
          "wheel"
          "systemd-journal" # read the system's log without root
        ];
      };
      time.timeZone = "Europe/Bucharest";
      i18n.defaultLocale = "en_US.UTF-8";
      zramSwap.enable = true;

      environment.systemPackages = with pkgs; [
        curl
        file
        git
        jq
        psmisc
      ];
    };

  nixos.pc.users.users.${user}.extraGroups = [
    "networkmanager"
    "video"
  ];

  # There, the login is a key, and there may be no password. On the laptop sudo asks for one.
  nixos.server.security.sudo.wheelNeedsPassword = false;
}
