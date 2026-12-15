{ inputs, ... }:
{
  flake.modules.nixos.phoebe = {
    imports = with inputs.self.modules.nixos; [
      # base
      system-base
      secrets
      impermanence
      no-sleep

      # boot
      efibootmgr
      lanzaboote
      initrd-ssh

      # extra
      nvidia

      # user
      max-server
    ];
    # The GPU is only used for compute; no settings GUI on a headless machine.
    hardware.nvidia.nvidiaSettings = false;

    system.stateVersion = "23.11";
  };
}
