# The server: an OVHcloud VPS. It boots by BIOS, and gets its addresses by DHCP.
{ config, inputs, ... }:
let
  inherit (config) nixos;
in
{
  hosts.server =
    { modulesPath, pkgs, ... }:
    {
      imports = [
        nixos.server
        inputs.disko.nixosModules.disko
        (modulesPath + "/profiles/qemu-guest.nix")
      ];

      boot = {
        loader.grub.enable = true; # on the disk that has the EF02 partition below
        # OVHcloud's console is the way in when SSH is not.
        kernelParams = [
          "console=ttyS0"
          "console=tty0"
        ];
      };

      # `install-server` erases this disk and makes it so. Named by its place: OVHcloud also attaches a tiny disk
      # with settings for cloud-init, and either one can be /dev/sda.
      disko.devices.disk.main = {
        device = "/dev/disk/by-path/pci-0000:01:00.0-scsi-0:0:0:0";
        content = {
          type = "gpt";
          partitions = {
            grub = {
              size = "1M";
              type = "EF02";
            };
            system = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };

      networking.useDHCP = false;
      systemd.network = {
        enable = true;
        networks."10-ethernet" = {
          matchConfig.Type = "ether";
          networkConfig = {
            DHCP = "yes";
            IPv6AcceptRA = true;
          };
        };
      };

      environment.systemPackages = [
        pkgs.wireguard-tools
        # The terminals used over SSH.
        pkgs.foot.terminfo
        pkgs.kitty.terminfo
      ];
    };
}
