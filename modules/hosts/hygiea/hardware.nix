{ inputs, ... }:
{
  flake.modules.nixos.hygiea =
    {
      lib,
      ...
    }:
    {
      imports = [
        inputs.nixos-hardware.nixosModules.raspberry-pi-4
      ];

      boot = {
        initrd = {
          availableKernelModules = [
            "xhci_pci"
            "usbhid"
            "usb_storage"
          ];
          systemd.tpm2.enable = false;
        };
        loader = {
          generic-extlinux-compatible.enable = true;
          grub.enable = false;
        };
      };

      fileSystems = {
        "/" = {
          device = "/dev/disk/by-label/NIXOS_SD";
          fsType = "ext4";
          options = [ "noatime" ];
        };
      };

      hardware.enableRedistributableFirmware = true;

      networking = {
        hostId = "15e1ade1";
        useDHCP = lib.mkDefault true;
      };
    };
}
