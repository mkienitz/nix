{ inputs, ... }:
{
  # max on a headless server: reached over SSH (YubiKeys only), with a
  # personal Rex server that outlives logins. Outgoing ssh only uses an agent
  # forwarded from the client.
  flake.modules.nixos.max-server =
    { config, lib, ... }:
    {
      imports = [
        inputs.self.modules.nixos.max-base
      ];
      users.users.max = {
        # Start max's user manager, and with it the Rex server, at boot and keep
        # it running after logout. Otherwise logout ends every Rex session.
        linger = true;
        openssh.authorizedKeys.keys = lib.filter (lib.hasPrefix "sk-") config.users.users.root.openssh.authorizedKeys.keys;
      };
      home-manager.users.max = {
        imports = with inputs.self.modules.homeManager; [
          max-base
          rex-server
          ssh-forwarded
        ];
      };
    };
}
