{ inputs, ... }:
{
  flake.modules.nixos.lanzaboote =
    {
      lib,
      options,
      ...
    }:
    {
      imports = [
        inputs.lanzaboote.nixosModules.lanzaboote
      ];
      config = {
        boot = {
          loader.systemd-boot.enable = lib.mkForce false;
          lanzaboote = {
            enable = true;
            pkiBundle = "/etc/secureboot";
          };
        };
      }
      # Only hosts with impermanence declare environment.persistence.
      // lib.optionalAttrs (options.environment ? persistence) {
        environment.persistence."/state".directories = [ "/etc/secureboot" ];
      };
    };
}
