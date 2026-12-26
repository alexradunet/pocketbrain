# Wi-Fi (`nmgui`, `nmtui`) and Bluetooth (`blueman-manager`, `bluetoothctl`). Their icons in the bar open the windows.
{
  nixos.pc =
    { pkgs, ... }:
    {
      networking.networkmanager.enable = true;
      services.resolved.enable = true; # NetworkManager hands it the DNS servers
      hardware.bluetooth.enable = true;
      services.blueman.enable = true;
      environment.systemPackages = with pkgs; [
        adwaita-icon-theme # the icons in both windows
        nmgui
      ];
    };

  # The bar has a Bluetooth icon already. ShowConnected would bring Blueman's own back.
  home.pc.dconf.settings."org/blueman/general".plugin-list = [
    "!StatusIcon"
    "!ShowConnected"
  ];
}
