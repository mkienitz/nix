{ config, inputs, ... }:
let
  inherit (config.constants) sshKeys;
in
{
  # max on a headless server: reached over SSH (YubiKeys, and Rex on iOS), with a
  # personal Rex server that outlives logins.
  flake.modules.nixos.max-server =
    { lib, ... }:
    {
      # Rex on iOS needs hmac-sha2-256, which NixOS leaves out by default.
      # mkOptionDefault appends it to the default list instead of replacing it.
      services.openssh.settings.Macs = lib.mkOptionDefault [ "hmac-sha2-256" ];
      imports = [
        inputs.self.modules.nixos.max
      ];
      users.users.max = {
        # Start max's user manager, and with it the Rex server, at boot and keep
        # it running after logout. Otherwise logout ends every Rex session.
        linger = true;
        openssh.authorizedKeys.keys = sshKeys.yubikeys ++ sshKeys.ios;
      };
      home-manager.users.max = {
        imports = [
          inputs.self.modules.homeManager.rex-server
        ];
      };
    };
}
