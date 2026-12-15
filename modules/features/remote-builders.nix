# io offloads Linux builds to the servers over SSH. Faster machines get a higher
# speedFactor; Nix skips builders it cannot reach and falls back to the rest.
# Builders are reached over the tailnet (modules/features/tailnet.nix), which
# also declares their host keys.
{ config, ... }:
let
  inherit (config.constants.tailnet) domain;
in
{
  flake.modules.darwin.io.nix = {
    distributedBuilds = true;
    buildMachines = [
      {
        protocol = "ssh-ng";
        system = "aarch64-linux";
        hostName = "gonggong.${domain}";
        maxJobs = 8;
        speedFactor = 2;
        supportedFeatures = [
          "big-parallel"
          "kvm"
        ];
      }
      {
        protocol = "ssh-ng";
        system = "x86_64-linux";
        hostName = "phoebe.${domain}";
        # Prefer the Ryzen 9 9950X3D when reachable.
        maxJobs = 8;
        speedFactor = 4;
        supportedFeatures = [
          "big-parallel"
          "kvm"
        ];
      }
      {
        protocol = "ssh-ng";
        system = "aarch64-linux";
        hostName = "phoebe.${domain}";
        # Emulated via binfmt (below); preferred over gonggong when reachable.
        # ARM guests cannot use this x86 host's KVM acceleration.
        maxJobs = 8;
        speedFactor = 4;
        supportedFeatures = [ "big-parallel" ];
      }
      {
        protocol = "ssh-ng";
        system = "x86_64-linux";
        hostName = "iapetus.${domain}";
        maxJobs = 8;
        supportedFeatures = [
          "big-parallel"
          "kvm"
        ];
      }
    ];
  };

  # Lets Phoebe serve as io's aarch64-linux builder.
  flake.modules.nixos.phoebe.boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
