# Prebuilt Raspberry Pi kernels from nixos-raspberrypi. Hygiea runs them; io
# builds Hygiea and must find the same cache.
let
  rpi-cache = {
    nix.settings = {
      extra-substituters = [ "https://nixos-raspberrypi.cachix.org" ];
      extra-trusted-public-keys = [
        "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
      ];
    };
  };
in
{
  flake.modules.nixos.hygiea = rpi-cache;
  flake.modules.darwin.io = rpi-cache;
}
