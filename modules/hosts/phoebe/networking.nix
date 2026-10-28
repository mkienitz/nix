_: {
  flake.modules.nixos.phoebe = _: {
    networking = {
      hostId = "de3825e6";
      useDHCP = false;
      interfaces.eno1 = {
        useDHCP = false;
        ipv4.addresses = [
          {
            address = "192.168.178.64";
            prefixLength = 24;
          }
        ];
      };
      defaultGateway = "192.168.178.1";
      nameservers = [
        "1.1.1.1"
        "1.0.0.1"
        "8.8.8.8"
      ];
    };
  };
}
