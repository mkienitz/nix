{
  flake.modules.darwin.io =
    { pkgs, ... }:
    {
      environment.systemPackages = [
        pkgs.coreutils
        pkgs.openssh
      ];

      nix = {
        # hygiea is built here and copied over by deploy, so io must see its kernel cache.
        settings = {
          extra-substituters = [ "https://nixos-raspberrypi.cachix.org" ];
          extra-trusted-public-keys = [
            "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
          ];
        };
        distributedBuilds = true;
        buildMachines = [
          {
            protocol = "ssh-ng";
            system = "aarch64-linux";
            hostName = "gonggong";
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
            hostName = "phoebe";
            # Prefer the Ryzen 9 9950X3D when reachable. Nix skips builders
            # whose SSH connection fails and tries the permanent builders.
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
            hostName = "phoebe";
            # Prefer the Ryzen builder for ARM package builds when reachable.
            # Keep gonggong available as a native ARM fallback.
            # ARM guests cannot use this x86 host's KVM acceleration.
            maxJobs = 8;
            speedFactor = 4;
            supportedFeatures = [ "big-parallel" ];
          }
          {
            protocol = "ssh-ng";
            system = "x86_64-linux";
            hostName = "iapetus";
            maxJobs = 8;
            supportedFeatures = [
              "big-parallel"
              "kvm"
            ];
          }
        ];
      };

      ids.gids.nixbld = 30000;

      system = {
        defaults = {
          CustomUserPreferences."org.gpgtools.common" = {
            DisableKeychain = false;
            UseKeychain = true;
          };
          finder = {
            AppleShowAllExtensions = true;
            _FXShowPosixPathInTitle = true;
          };
          dock.autohide = true;
          NSGlobalDomain = {
            AppleShowAllExtensions = true;
            NSWindowShouldDragOnGesture = true;
            InitialKeyRepeat = 14;
            KeyRepeat = 1;
          };
        };
        stateVersion = 5;
      };
    };
}
