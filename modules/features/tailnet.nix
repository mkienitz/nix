# Tailnet: Headscale on gonggong coordinates Tailscale clients on every host.
# Settings and the access policy live here; users, node registrations and
# pre-auth keys live in Headscale's database (see the README).
{
  config,
  inputs,
  lib,
  ...
}:
let
  inherit (config.constants) lan;
  inherit (config.flake) hosts;

  serverDomain = "hs.maxkienitz.com";
  # MagicDNS names are <host>.${baseDomain}; must differ from serverDomain.
  baseDomain = config.constants.tailnet.domain;
  port = 8080;
  # Every NixOS host joins as a tagged server; io joins by hand as max.
  servers = lib.attrNames (lib.filterAttrs (_: host: host.class == "nixos") hosts);
  router = "iapetus";

  # HuJSON policy, read from a file so the CLI and API cannot change it.
  policy = {
    tagOwners = {
      "tag:server" = [ "max@" ];
    };
    # Routes are approved without a manual step. Which host advertises them
    # is declared per host in Nix, so a separate router tag adds nothing.
    autoApprovers.routes = builtins.listToAttrs (
      map (subnet: {
        name = subnet;
        value = [ "tag:server" ];
      }) lan.subnets
    );
    grants = [
      # My own devices reach everything, the LANs behind the router included.
      {
        src = [ "max@" ];
        dst = [ "*" ];
        ip = [ "*" ];
      }
      # Servers reach each other (remote builds, backups), not my devices.
      {
        src = [ "tag:server" ];
        dst = [ "tag:server" ];
        ip = [ "*" ];
      }
    ];
  };

  client =
    {
      config,
      lib,
      options,
      ...
    }:
    {
      config = {
        age.secrets.tailnet-preauth-key.rekeyFile = inputs.secrets + "/tailnet-preauth-key.age";
        services.tailscale = {
          enable = true;
          # Only used to join; the key's tag makes the node a tag:server.
          authKeyFile = config.age.secrets.tailnet-preauth-key.path;
          extraUpFlags = [ "--login-server=https://${serverDomain}" ];
          # Direct connections (UDP 41641) instead of relaying through DERP.
          openFirewall = true;
        };
      }
      # The node key must survive reboots, or the host joins again as a new node.
      // lib.optionalAttrs (options.environment ? persistence) {
        environment.persistence."/persist".directories = [ "/var/lib/tailscale" ];
      };
    };

  # Headscale itself, behind nginx on gonggong.
  server =
    { pkgs, ... }:
    {
      imports = [
        (inputs.self.factory.nginxAcmeProxy {
          name = "headscale";
          domain = serverDomain;
          address = "127.0.0.1";
          inherit port;
        })
      ];

      services.headscale = {
        enable = true;
        address = "127.0.0.1";
        inherit port;
        settings = {
          server_url = "https://${serverDomain}";
          trusted_proxies = [
            "127.0.0.1/32"
            "::1/128"
          ];
          derp.server = {
            enabled = true;
            region_id = 999;
            region_code = "gonggong";
            region_name = "gonggong (Hetzner)";
            stun_listen_addr = "0.0.0.0:3478";
            ipv4 = hosts.gonggong.address;
          };
          dns = {
            magic_dns = true;
            base_domain = baseDomain;
            # Keep each host's own resolver; MagicDNS only adds tailnet names.
            override_local_dns = false;
          };
          policy.path = pkgs.writeText "headscale-policy.json" (builtins.toJSON policy);
        };
      };

      # STUN for the embedded DERP server; DERP itself runs over HTTPS.
      networking.firewall.allowedUDPPorts = [ 3478 ];

      services.nginx.virtualHosts.${serverDomain} = {
        locations."/" = {
          recommendedProxySettings = true;
          extraConfig = ''
            proxy_buffering off;
          '';
        };
        # Tailscale clients connect directly (DNS-only record), so they cannot
        # present Cloudflare's origin-pull certificate (nginx-cloudflare).
        extraConfig = ''
          ssl_verify_client off;
        '';
      };
    };
in
{
  flake.modules.nixos = lib.mkMerge [
    (lib.genAttrs servers (_: client))
    { gonggong = server; }
    {
      # Reaches the home LAN and, through the FRITZ!Box link, the second home.
      # Tailscale masquerades the traffic, so the FRITZ!Boxes need no routes.
      ${router}.services.tailscale = {
        useRoutingFeatures = "server";
        extraSetFlags = [ "--advertise-routes=${lib.concatStringsSep "," lan.subnets}" ];
      };
    }
  ];

  flake.modules.darwin.io = {
    # Joins interactively once (see the README); nix-darwin has no authKeyFile.
    services.tailscale.enable = true;
    # tailscaled writes /etc/resolver/${baseDomain} itself for MagicDNS and
    # refuses a symlink there, so nix-darwin must not manage that file.
    # Host keys for root's remote builds and for my own ssh.
    programs.ssh.knownHosts = lib.mapAttrs (name: host: {
      hostNames = [
        name
        "${name}.${baseDomain}"
      ]
      ++ lib.optional (host.address != null) host.address;
      publicKey = host.hostPubkey;
    }) (lib.removeAttrs hosts [ "io" ]);
  };
}
