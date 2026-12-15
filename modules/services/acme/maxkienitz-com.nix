{ config, inputs, ... }:
let
  inherit (config.constants) acmeEmail;
in
{
  config.flake.factory.acmeCert =
    { domain }:
    {
      config,
      lib,
      options,
      ...
    }:
    {
      _class = "nixos";
      imports = [ inputs.self.modules.nixos._acme-maxkienitz-com ];
      config = {
        security.acme.certs.${domain}.inheritDefaults = true;
      }
      // lib.optionalAttrs (options.environment ? persistence) {
        environment.persistence = lib.mkIf (config.fileSystems ? "/state") {
          "/state".directories = [ "/var/lib/acme/${domain}" ];
        };
      };
    };

  config.flake.modules.nixos._acme-maxkienitz-com =
    { config, ... }:
    {
      age.secrets.acme-cloudflare-zone-token.rekeyFile =
        inputs.secrets + "/acme-cloudflare-zone-token.age";
      age.secrets.acme-cloudflare-dns-token.rekeyFile = inputs.secrets + "/acme-cloudflare-dns-token.age";
      security.acme = {
        acceptTerms = true;
        defaults = {
          email = acmeEmail;
          dnsProvider = "cloudflare";
          dnsResolver = "1.1.1.1:53";
          dnsAuthoritativePropagationCheck = true;
          dnsRecursivePropagationCheck = true;
          reloadServices = [ "nginx" ];
          credentialFiles = {
            CF_ZONE_API_TOKEN_FILE = config.age.secrets.acme-cloudflare-zone-token.path;
            CF_DNS_API_TOKEN_FILE = config.age.secrets.acme-cloudflare-dns-token.path;
          };
          group = "nginx";
        };
      };
    };
}
