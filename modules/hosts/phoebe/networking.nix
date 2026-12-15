{ config, ... }:
let
  inherit (config.constants) lan;
in
{
  flake.modules.nixos.phoebe = {
    networking = {
      hostId = "de3825e6";
      useDHCP = false;
      interfaces.eno1 = {
        useDHCP = false;
        ipv4.addresses = [
          {
            inherit (config.flake.hosts.phoebe) address;
            inherit (lan) prefixLength;
          }
        ];
      };
      defaultGateway = lan.gateway;
      nameservers = [
        "1.1.1.1"
        "1.0.0.1"
        "8.8.8.8"
      ];
    };
  };
}
