{ inputs, ... }:
{
  flake.modules.darwin.io =
    { pkgs, ... }:
    {
      imports = with inputs.self.modules.darwin; [
        system-base
        secrets
        macos-defaults
        # user
        max
      ];

      environment.systemPackages = [
        pkgs.coreutils
        pkgs.openssh
      ];

      ids.gids.nixbld = 30000;
      system.stateVersion = 5;
    };
}
