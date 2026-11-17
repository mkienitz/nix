{
  flake.modules.nixos.efibootmgr =
    { pkgs, ... }:
    let
      switch-to-windows = pkgs.writeShellApplication {
        name = "switch-to-windows";
        runtimeInputs = [
          pkgs.efibootmgr
          pkgs.systemd
        ];
        text = ''
          efibootmgr -n 0000
          exec systemctl reboot
        '';
      };
      packages = [
        # Also add efibootmgr to shell
        pkgs.efibootmgr
        switch-to-windows
      ];
    in
    {
      boot.initrd.systemd.initrdBin = packages;
      environment.systemPackages = packages;
    };
}
