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

      nix.settings = {
        extra-substituters = [ "https://nixos-raspberrypi.cachix.org" ];
        extra-trusted-public-keys = [
          "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
        ];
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
