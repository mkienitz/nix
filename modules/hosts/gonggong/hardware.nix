{
  flake.modules.nixos.gonggong =
    { modulesPath, ... }:
    {
      imports = [
        (modulesPath + "/profiles/qemu-guest.nix")
      ];

      boot = {
        initrd = {
          availableKernelModules = [
            "xhci_pci"
            "usbhid"
            "sr_mod"
          ];
        };
        loader = {
          efi.canTouchEfiVariables = true;
          systemd-boot.enable = true;
        };
        zfs.forceImportRoot = false;
      };

      fileSystems = {
        "/" = {
          device = "rpool/root";
          fsType = "zfs";
          options = [ "zfsutil" ];
        };

        # Reserved for max, should gonggong also run max-server.
        "/home/max" = {
          device = "rpool/home";
          fsType = "zfs";
          options = [ "zfsutil" ];
        };

        "/boot" = {
          device = "/dev/disk/by-uuid/4A0D-5796";
          fsType = "vfat";
        };
      };

      networking = {
        hostId = "600a1d45";
        useDHCP = true;
      };
    };
}
