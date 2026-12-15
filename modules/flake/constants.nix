{ lib, ... }:
{
  # Values shared by several features. Not a flake output: feature files read
  # them from the flake-parts `config.constants`.
  options.constants = lib.mkOption {
    type = lib.types.attrsOf lib.types.unspecified;
    default = { };
  };

  config.constants = {
    acmeEmail = "contact@maxkienitz.com";

    sshKeys = {
      yubikeys = [
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIKbdbkaOUCITGKH/XfDVg00dPE+iRHPFhNIUZ/SK+rbmAAAAC3NzaDpHZW5lcmFs YubiKey_5C_NFC_General"
        "sk-ssh-ed25519@openssh.com AAAAGnNrLXNzaC1lZDI1NTE5QG9wZW5zc2guY29tAAAAIPZeqY74R3BJej5SHvHTjQ/LqRcl3KMFCdQ01msy5mjRAAAACnNzaDpCYWNrdXA= YubiKey_5C_Backup"
      ];
      ioRoot = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIWPlordUa2k1CrHiFeROhIwv055d3ntijlu61s/cAuH root@MBP";
    };

    # Hosts are reachable as <host>.${tailnet.domain} (modules/features/tailnet.nix).
    tailnet.domain = "ts.maxkienitz.com";

    lan = {
      prefixLength = 24;
      gateway = "192.168.69.1";
      broadcast = "192.168.69.255";
      # The home network and the Second Home Network, joined by FRITZ!Box-to-FRITZ!Box WireGuard link.
      subnets = [
        "192.168.69.0/24"
        "192.168.178.0/24"
      ];
      subnets6 = [
        "fd1b:2805:7f35::/64"
        "fdf8:73b4:d148::/64"
      ];
    };
  };
}
