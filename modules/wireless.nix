# Wi-Fi (`nmtui`) and Bluetooth (`bluetoothctl`).
{
  nixos.pc = {
    networking.networkmanager.enable = true;
    services.resolved.enable = true; # NetworkManager hands it the DNS servers
    hardware.bluetooth.enable = true;
  };
}
