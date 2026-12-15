# A login in front of services that have none of their own. Authelia runs on
# gonggong and serves the portal at auth.maxkienitz.com; its session cookie
# covers every *.maxkienitz.com host. A vhost opts in with
# `inputs.self.factory.autheliaGuard { domain = ...; }`, which makes its nginx
# ask Authelia, over the tailnet, before passing a request on.
#
# Users live in the `authelia-users` secret (Authelia's users YAML, see the
# README). Passkeys are registered in the portal's settings; the one-time code
# for that is written to the notifier file on gonggong.
{ config, inputs, ... }:
let
  inherit (config.constants) tailnet;

  zone = "maxkienitz.com";
  portalDomain = "auth.${zone}";
  portalHost = "gonggong";
  port = 9091;
  stateDir = "/var/lib/authelia-main";
in
{
  flake.modules.nixos.authelia =
    { config, ... }:
    let
      instance = config.services.authelia.instances.main;
      secret = {
        owner = instance.user;
        inherit (instance) group;
        mode = "0400";
      };
      random = secret // {
        generator.script = { pkgs, ... }: "${pkgs.openssl}/bin/openssl rand -hex 64";
      };
    in
    {
      imports = [
        (inputs.self.factory.nginxProxy {
          name = "authelia";
          domain = portalDomain;
          address = "127.0.0.1";
          inherit port;
        })
      ];

      age.secrets = {
        authelia-jwt-secret = random;
        authelia-session-secret = random;
        authelia-storage-key = random;
        authelia-users = secret // {
          rekeyFile = inputs.secrets + "/authelia-users.age";
        };
      };

      services.authelia.instances.main = {
        enable = true;
        secrets = {
          jwtSecretFile = config.age.secrets.authelia-jwt-secret.path;
          sessionSecretFile = config.age.secrets.authelia-session-secret.path;
          storageEncryptionKeyFile = config.age.secrets.authelia-storage-key.path;
        };
        settings = {
          theme = "auto";
          # Other hosts reach it over the tailnet; the firewall keeps it there.
          server.address = "tcp://:${toString port}/";
          log.level = "info";
          authentication_backend = {
            file.path = config.age.secrets.authelia-users.path;
            password_reset.disable = true;
          };
          session.cookies = [
            {
              domain = zone;
              authelia_url = "https://${portalDomain}";
            }
          ];
          storage.local.path = "${stateDir}/db.sqlite3";
          notifier.filesystem.filename = "${stateDir}/notification.txt";
          webauthn.enable_passkey_login = true;
          access_control = {
            default_policy = "deny";
            rules = [
              {
                domain = "*.${zone}";
                policy = "one_factor";
              }
            ];
          };
        };
      };

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];

      services.nginx.virtualHosts.${portalDomain} = {
        enableACME = true;
        locations."/".recommendedProxySettings = true;
      };
    };

  # Lets only users logged in to Authelia reach the vhost for `domain`.
  flake.factory.autheliaGuard =
    { domain }:
    { config, ... }:
    let
      local = config.networking.hostName == portalHost;
      authz = "http://${
        if local then "127.0.0.1" else "${portalHost}.${tailnet.domain}"
      }:${toString port}/api/authz/auth-request";
    in
    {
      _class = "nixos";
      services.nginx.virtualHosts.${domain}.locations = {
        "/internal/authelia/authz".extraConfig = ''
          internal;
          ${
            # Resolve the tailnet name per request (MagicDNS), so nginx starts
            # even before Tailscale is up.
            if local then "" else "resolver 100.100.100.100 valid=60s;"
          }
          set $authelia_authz ${authz};
          proxy_pass $authelia_authz;
          proxy_pass_request_body off;
          proxy_set_header Content-Length "";
          proxy_set_header X-Original-Method $request_method;
          proxy_set_header X-Original-URL $scheme://$http_host$request_uri;
          proxy_set_header X-Forwarded-For $remote_addr;
        '';
        "/".extraConfig = ''
          auth_request /internal/authelia/authz;
          auth_request_set $user $upstream_http_remote_user;
          auth_request_set $email $upstream_http_remote_email;
          auth_request_set $redirection_url $upstream_http_location;
          error_page 401 =302 $redirection_url;
          proxy_set_header Remote-User $user;
          proxy_set_header Remote-Email $email;
        '';
      };
    };
}
