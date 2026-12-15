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
      # Nameservers come from system-base (systemd-resolved, DNS-over-TLS).
      defaultGateway = lan.gateway;
    };
    # DHCP in stage 1, for SSH unlock (initrd-ssh).
    boot.initrd.systemd.network.networks."10-eno1" = {
      matchConfig.Name = "eno1";
      DHCP = "yes";
    };
  };
}
