{ inputs, ... }:
{
  perSystem =
    {
      system,
      ...
    }:
    {
      _module.args.pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
        overlays = [
          inputs.brother_ql.overlays.default
          (final: _prev: {
            deploy = final.callPackage (import (inputs.packages + "/deploy.nix")) { };
            cleanup = final.callPackage (import (inputs.packages + "/cleanup")) { };
            phoebe-control = final.callPackage (import (inputs.packages + "/phoebe-control")) { };
          })
        ];
      };
    };
}
