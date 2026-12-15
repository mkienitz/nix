{ inputs, ... }:
{
  imports = [
    inputs.devshell.flakeModule
  ];

  perSystem =
    {
      config,
      pkgs,
      lib,
      ...
    }:
    {
      devshells.default = {
        packages = [
          config.treefmt.build.wrapper
          pkgs.nil
        ];
        devshell.startup.pre-commit.text = lib.mkIf (
          config ? pre-commit
        ) config.pre-commit.installationScript;
        commands = [
          {
            package = pkgs.deploy;
            help = "deploy config to host";
            category = "deployment";
          }
          {
            package = config.packages.dns;
            help = "preview or push the maxkienitz.com DNS zone";
            category = "deployment";
          }
          {
            name = "drs";
            command = "sudo darwin-rebuild switch --flake .#io --show-trace";
            help = "rebuild darwin system";
            category = "deployment";
          }
          {
            package = pkgs.deadnix;
            help = "scan nix files for dead code";
            category = "lint";
          }
          {
            package = pkgs.statix;
            help = "lint nix files";
            category = "lint";
          }
          {
            package = pkgs.nix-tree;
            help = "browse dependency graph of derivations";
            category = "other";
          }
          {
            package = pkgs.cleanup;
            help = "cleanup direnv mess";
            category = "other";
          }
        ];
      };
    };
}
