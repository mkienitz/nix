{
  config,
  inputs,
  lib,
  withSystem,
  ...
}:
let
  configurationsFor =
    class:
    lib.mapAttrs (name: _: (config.flake.factory.host name).${name}) (
      lib.filterAttrs (_: host: host.class == class) config.flake.hosts
    );
in
{
  options.flake.hosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          class = lib.mkOption {
            type = lib.types.enum [
              "nixos"
              "darwin"
            ];
          };
          system = lib.mkOption {
            type = lib.types.str;
          };
          address = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "Address other machines use to reach the host.";
          };
          hostPubkey = lib.mkOption {
            type = lib.types.str;
            description = "The host's SSH ed25519 public key, which agenix-rekey encrypts to.";
          };
        };
      }
    );
    default = { };
  };

  options.flake.factory = lib.mkOption {
    type = lib.types.attrsOf lib.types.unspecified;
    default = { };
  };

  config.flake.nixosConfigurations = configurationsFor "nixos";
  config.flake.darwinConfigurations = configurationsFor "darwin";

  config.flake.factory.host =
    hostName:
    let
      inherit (config.flake.hosts.${hostName}) class hostPubkey system;
      isDarwin = class == "darwin";
      mkSystem = if isDarwin then inputs.nix-darwin.lib.darwinSystem else inputs.nixpkgs.lib.nixosSystem;
    in
    withSystem system (
      { pkgs, ... }:
      {
        ${hostName} = mkSystem {
          modules = [
            inputs.self.modules.${class}.${hostName}
            {
              networking.hostName = hostName;
              nixpkgs = {
                hostPlatform = system;
                inherit (pkgs) overlays config;
              };
              age.rekey = { inherit hostPubkey; };
            }
            (lib.optionalAttrs isDarwin {
              networking.computerName = hostName;
            })
          ];
        };
      }
    );
}
