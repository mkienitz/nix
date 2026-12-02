{ inputs, ... }:
{
  flake.modules.nixos.bipper =
    { config, ... }:
    let
      domain = "bipper.maxkienitz.com";
    in
    {
      imports = [
        inputs.bipper.nixosModules.default
        (inputs.self.factory.nginxProxy {
          name = "bipper";
          inherit domain;
          inherit (config.services.bipper) address port;
        })
      ];

      services.bipper = {
        enable = true;
        address = "127.0.0.1";
        port = 3939;
        storageDuration = "1h";
      };

      services.nginx.virtualHosts.${domain} = {
        enableACME = true;
        locations."/" = {
          proxyPass = "http://bipper/";
          extraConfig = ''
            client_max_body_size 500M;
          '';
        };
      };
    };
}
