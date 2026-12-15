{ config, inputs, ... }:
let
  inherit (config.constants) sshKeys;
in
{
  # max on a headless server: reached over SSH (YubiKeys only), with a
  # personal Rex server that outlives logins.
  flake.modules.nixos.max-server = {
    imports = [
      inputs.self.modules.nixos.max
    ];
    users.users.max = {
      # Start max's user manager, and with it the Rex server, at boot and keep
      # it running after logout. Otherwise logout ends every Rex session.
      linger = true;
      openssh.authorizedKeys.keys = sshKeys.yubikeys;
    };
    home-manager.users.max = {
      imports = [
        inputs.self.modules.homeManager.rex-server
      ];
    };
  };
}
