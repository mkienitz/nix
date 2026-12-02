{ inputs, ... }:
{
  flake.modules.nixos.coffee-vault =
    { config, ... }:
    let
      coffeeVaultDomain = "coffee.maxkienitz.com";
    in
    {
      imports = [
        inputs.coffee-vault.nixosModules.default
        inputs.coffee-vault-print.nixosModules.default
        (inputs.self.factory.nginxAcmeProxy {
          name = "coffee-vault";
          domain = coffeeVaultDomain;
          inherit (config.services.coffee-vault) address port;
        })
      ];

      environment.persistence = {
        "/persist".directories = [
          {
            directory = config.services.coffee-vault.workingDirectory;
            user = "coffee-vault";
            group = "coffee-vault";
            mode = "0750";
          }
        ];
      };

      services = {
        coffee-vault = {
          enable = true;
          port = 33333;
          domain = coffeeVaultDomain;
        };
        coffee-vault-print = {
          enable = true;
          port = 55555;
        };
      };
    };
}
