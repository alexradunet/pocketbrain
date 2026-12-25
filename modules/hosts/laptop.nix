# The laptop: a Lenovo with an AMD Ryzen 7 7840HS, one NVMe disk, encrypted as a whole but for /boot.
{ config, inputs, ... }:
let
  inherit (config) nixos;
in
{
  hosts.laptop = {
    imports = [
      nixos.pc
      inputs.disko.nixosModules.disko
    ];

    hardware = {
      enableRedistributableFirmware = true;
      cpu.amd.updateMicrocode = true;
      graphics.enable = true;
    };
    boot = {
      loader = {
        systemd-boot = {
          enable = true;
          configurationLimit = 15; # what fits in /boot
        };
        efi.canTouchEfiVariables = true;
      };
      initrd = {
        availableKernelModules = [
          "nvme"
          "xhci_pci"
          "thunderbolt"
          "usb_storage"
          "usbhid"
          "sd_mod"
        ];
      };
      kernelModules = [ "kvm-amd" ];
    };

    # `install-laptop` erases this disk and makes it so.
    disko.devices.disk.main = {
      device = "/dev/nvme0n1";
      content = {
        type = "gpt";
        partitions = {
          boot = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          system = {
            size = "100%";
            content = {
              type = "luks";
              name = "system";
              settings.allowDiscards = true;
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };
  };
}
