{ inputs, ... }:
{
  flake.modules.nixos.phoebe =
    { lib, ... }:
    let
      noSleepSettings = {
        AllowSuspend = false;
        AllowHibernation = false;
        AllowHybridSleep = false;
        AllowSuspendThenHibernate = false;
      };
      noSleepUnits =
        lib.genAttrs
          [
            "sleep.target"
            "suspend.target"
            "hibernate.target"
            "hybrid-sleep.target"
            "suspend-then-hibernate.target"
            "systemd-suspend.service"
            "systemd-hibernate.service"
            "systemd-hybrid-sleep.service"
            "systemd-suspend-then-hibernate.service"
          ]
          (_: {
            enable = lib.mkForce false;
          });
    in
    {
      imports = with inputs.self.modules.nixos; [
        # base
        system-base
        secrets
        impermanence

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

      # Keep this headless machine reachable, independently of login/session state.
      systemd = {
        sleep.settings.Sleep = lib.mkForce noSleepSettings;
        units = noSleepUnits;
      };
      services.logind.settings.Login = {
        IdleAction = lib.mkForce "ignore";
        HandleLidSwitch = lib.mkForce "ignore";
        HandleLidSwitchExternalPower = lib.mkForce "ignore";
        HandleLidSwitchDocked = lib.mkForce "ignore";
        HandleSuspendKey = lib.mkForce "ignore";
        HandleSuspendKeyLongPress = lib.mkForce "ignore";
        HandleHibernateKey = lib.mkForce "ignore";
        HandleHibernateKeyLongPress = lib.mkForce "ignore";
      };

      # Stage 1 has its own systemd configuration, including while awaiting unlock.
      boot.initrd.systemd = {
        units = noSleepUnits;
        contents."/etc/systemd/sleep.conf".text = lib.generators.toINI { } {
          Sleep = noSleepSettings;
        };
      };
    };
}
