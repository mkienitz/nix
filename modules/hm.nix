{ inputs, ... }:
{
  flake.modules.nixos.home-manager = {
    imports = [
      inputs.home-manager.nixosModules.default
      inputs.self.modules.generic.home-manager
    ];
  };

  flake.modules.darwin.home-manager = {
    imports = [
      inputs.home-manager.darwinModules.default
      inputs.self.modules.generic.home-manager
    ];
  };

  flake.modules.generic.home-manager =
    { lib, options, ... }:
    {
      home-manager = {
        useGlobalPkgs = true;
        # Without impermanence, nothing declares home.persistence; the stub
        # lets Home Manager features persist paths on every host.
        sharedModules = lib.optional (
          !(options.environment ? persistence)
        ) inputs.self.modules.homeManager.impermanence-glue;
      };
    };
}
