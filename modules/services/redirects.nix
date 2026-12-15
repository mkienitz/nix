{
  flake.modules.nixos.redirects = {
    services.nginx = {
      virtualHosts."paypal.maxkienitz.com" = {
        forceSSL = true;
        enableACME = true;
        locations."/".extraConfig = ''
          return 302 https://www.paypal.com/paypalme/maximiliankienitz;
        '';
      };
    };
  };
}
