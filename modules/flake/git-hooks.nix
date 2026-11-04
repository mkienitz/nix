{ inputs, ... }:
{
  imports = [
    inputs.git-hooks.flakeModule
  ];

  perSystem =
    { config, ... }:
    {
      pre-commit.settings.hooks.treefmt.enable = config ? treefmt;
    };
}
