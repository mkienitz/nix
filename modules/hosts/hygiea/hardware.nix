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
        # Use the community flake's prebuilt package set without local overlays.
        kernelPackages = inputs.nixos-raspberrypi.packages.aarch64-linux.linuxPackages_rpi4;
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
      # The cached kernel predates nixpkgs' buildDTBs and target attributes.
      hardware.deviceTree.enable = true;
      system.boot.loader.kernelFile = "Image";

      networking = {
        hostId = "15e1ade1";
        useDHCP = lib.mkDefault true;
      };
    };
}
