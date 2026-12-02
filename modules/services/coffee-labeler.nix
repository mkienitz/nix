{ inputs, ... }:
{
  flake.modules.nixos.coffee-labeler =
    let
      coffee-labeler-domain = "label.maxkienitz.com";
    in
    { config, ... }:
    {
      imports = [
        inputs.coffee-labeler.nixosModules.default
        (inputs.self.factory.nginxAcmeProxy {
          name = "coffee-labeler";
          domain = coffee-labeler-domain;
          inherit (config.services.coffee-labeler) address port;
        })
      ];

      services.coffee-labeler = {
        enable = true;
        address = "127.0.0.1";
        port = 10000;
        printer-address = "192.168.69.120";
        printer-port = 9100;
      };

      services.nginx.virtualHosts.${coffee-labeler-domain}.locations."/".extraConfig = ''
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-Host $host;
        proxy_set_header X-Forwarded-Proto $scheme;
      '';
    };
}
