{ inputs, ... }:
{
  flake.modules.nixos.coffee-vault =
    { config, ... }:
    let
      coffeeVaultDomain = "coffee.maxkienitz.com";
      # printService = config.services.coffee-vault-print;
      # printProxy = {
      #   proxyPass = "http://${printService.host}:${toString printService.port}";
      # };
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
        (inputs.self.factory.autheliaGuard { domain = coffeeVaultDomain; })
        # (inputs.self.factory.acmeCert { domain = coffeeVaultPrintDomain; })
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
        # nginx.virtualHosts.${coffeeVaultPrintDomain} = {
        #   forceSSL = true;
        #   useACMEHost = coffeeVaultPrintDomain;
        #   locations = {
        #     "= /docs" = printProxy;
        #     "/docs/" = printProxy;
        #     "= /openapi.json" = printProxy;
        #     "/".return = "404";
        #   };
        # };
      };
    };
}
