_: {
  flake.modules.nixos.initrd-ssh =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      initrdHostKeyPath = "/etc/ssh/initrd_host_ed25519_key";
    in
    {
      boot = {
        initrd = {
          # /run survives switch-root. Keep the initrd key outside agenix's
          # runtime directory so it can create /run/agenix as a symlink.
          secrets.${initrdHostKeyPath} = lib.mkForce config.age.secrets.initrd-host-ssh-key.path;
          systemd = {
            users.root.shell = "${pkgs.bashInteractive}/bin/bash";
            storePaths = [ "${pkgs.bashInteractive}/bin/bash" ];
            network = {
              enable = true;
              # TODO extract option
              networks."10-eno1" = {
                matchConfig.Name = "eno1";
                DHCP = "yes";
              };
            };
          };
          network = {
            enable = true;
            ssh = {
              enable = true;
              port = 4;
              hostKeys = [ initrdHostKeyPath ];
              authorizedKeys = [
                "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKbdbkaOUCITGKH/XfDVg00dPE+iRHPFhNIUZ/SK+rbmAAAAC3NzaDpHZW5lcmFs YubiKey_5C_NFC_General"
                "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPZeqY74R3BJej5SHvHTjQ/LqRcl3KMFCdQ01msy5mjRAAAACnNzaDpCYWNrdXA= YubiKey_5C_Backup"
              ];
            };
          };
        };
      };
      # The built-in generator writes to /proc/self/fd/3, which does not exist
      # on Darwin, and masks ssh-keygen failures, producing an empty secret.
      age.secrets.initrd-host-ssh-key.generator.script =
        { pkgs, ... }:
        ''
          (
            keyDir=$(${pkgs.coreutils}/bin/mktemp -d) || exit
            trap '${pkgs.coreutils}/bin/rm -rf "$keyDir"' EXIT
            ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -f "$keyDir/key" || exit
            ${pkgs.coreutils}/bin/cat "$keyDir/key"
          )
        '';
      system.activationScripts = {
        # Make sure that there is always a valid initrd hostkey available that can be installed into
        # the initrd. When bootstrapping a system (or re-installing), agenix cannot succeed in decrypting
        # whatever is given, since the correct hostkey doesn't even exist yet. We still require
        # a valid hostkey to be available so that the initrd can be generated successfully.
        # The correct initrd host-key will be installed with the next update after the host is booted
        # for the first time, and the secrets were rekeyed for the the new host identity.
        agenixEnsureInitrdHostkey = {
          text = ''
            [[ -e ${config.age.secrets.initrd-host-ssh-key.path} ]] \
              || ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -N "" -f ${config.age.secrets.initrd-host-ssh-key.path}
          '';
          deps = [
            "agenixInstall"
            "users"
          ];
        };
        agenixChown.deps = [ "agenixEnsureInitrdHostkey" ];
      };
    };

}
