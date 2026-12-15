# Wake Phoebe from the workstation: Phoebe arms Wake-on-LAN, Iapetus relays the
# magic packet on the LAN, and phoebe-control drives it all over SSH.
{ config, inputs, ... }:
let
  phoebe = {
    inherit (config.flake.hosts.phoebe) address;
    interface = "eno1";
    mac = "c8:7f:54:0b:ed:c0";
  };
  relay = "iapetus";
in
{
  perSystem =
    { pkgs, ... }:
    {
      packages.phoebe-control = pkgs.callPackage (inputs.packages + "/phoebe-control") {
        host = phoebe.address;
        inherit (phoebe) mac;
        wolRelay = relay;
        wolBroadcast = config.constants.lan.broadcast;
      };
    };

  # Arm Ethernet wake without enabling any system sleep modes.
  flake.modules.nixos.phoebe.networking.interfaces.${phoebe.interface}.wakeOnLan = {
    enable = true;
    policy = [ "magic" ];
  };

  flake.modules.nixos.${relay} =
    { pkgs, ... }:
    {
      environment.systemPackages = [ pkgs.wakeonlan ];
    };

  flake.modules.homeManager.max =
    { pkgs, ... }:
    {
      home.packages = [
        inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.phoebe-control
      ];
    };
}
