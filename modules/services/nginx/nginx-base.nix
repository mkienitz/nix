{ inputs, lib, ... }:
{
  config.flake.modules.nixos.nginx-base = {
    networking.firewall.allowedTCPPorts = [
      80
      443
    ];

    services.nginx = {
      enable = true;
    };

    # ACME setup restores certificate permissions during activation, even
    # when the individual certificate units are already active.
    systemd.services.nginx.after = [ "acme-setup.service" ];
    systemd.services.nginx-config-reload.after = [ "acme-setup.service" ];
  };

  config.flake.factory.nginxProxy =
    {
      name,
      domain,
      address,
      port,
    }:
    {
      _class = "nixos";
      services.nginx = {
        upstreams.${name} = {
          servers."${address}:${toString port}" = { };
          extraConfig = ''
            zone ${name} 64k;
            keepalive 5;
          '';
        };
        virtualHosts.${domain} = {
          forceSSL = lib.mkDefault true;
          locations."/" = {
            proxyPass = lib.mkDefault "http://${name}";
            proxyWebsockets = lib.mkDefault true;
          };
        };
      };
    };

  config.flake.factory.nginxAcmeProxy =
    {
      name,
      domain,
      address,
      port,
    }:
    {
      _class = "nixos";
      imports = with inputs.self.factory; [
        (acmeCert { inherit domain; })
        (nginxProxy {
          inherit
            name
            domain
            address
            port
            ;
        })
      ];
      services.nginx.virtualHosts.${domain}.useACMEHost = domain;
    };
}
