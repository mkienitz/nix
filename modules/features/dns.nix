# The maxkienitz.com zone on Cloudflare, managed with DNSControl. Every nginx
# virtual host of a NixOS host gets a record for that host; the rest is
# declared below. `dns preview` shows the difference to the live zone,
# `dns push` applies it. Records missing here are deleted on push.
{
  config,
  inputs,
  lib,
  ...
}:
let
  zone = "maxkienitz.com";
  inherit (config.flake) hosts nixosConfigurations;

  # Their sites are proxied by Cloudflare: CNAME to the apex, which points at
  # the host (nginx-cloudflare only accepts Cloudflare's origin pulls).
  proxiedHosts = [ "gonggong" ];
  # Names on those hosts that must bypass the proxy.
  dnsOnly = [ "hs" ];

  a = name: value: proxied: {
    type = "A";
    inherit name value proxied;
  };
  cname = name: value: proxied: {
    type = "CNAME";
    inherit name value proxied;
  };
  txt = name: value: {
    type = "TXT";
    inherit name value;
  };

  # Records for the virtual hosts in the zone, e.g. "paperless" -> iapetus.
  served = lib.concatLists (
    lib.mapAttrsToList (
      host: nixos:
      let
        names = map (lib.removeSuffix ".${zone}") (
          lib.filter (lib.hasSuffix ".${zone}") (lib.attrNames nixos.config.services.nginx.virtualHosts)
        );
        inherit (hosts.${host}) address;
        proxied = lib.elem host proxiedHosts;
      in
      map (
        name:
        if proxied && !(lib.elem name dnsOnly) then cname name "${zone}." true else a name address false
      ) names
    ) nixosConfigurations
  );

  declared = [
    # The apex and www (proxied, to gonggong).
    (a "@" hosts.gonggong.address true)
    {
      type = "AAAA";
      name = "@";
      value = "2a01:4f8:c012:1403::";
      proxied = true;
    }
    (cname "www" "${zone}." true)
    # Not in Nix.
    (a "nas" "192.168.69.102" false)
    # Marks *.ts.maxkienitz.com as the tailnet's (MagicDNS names, not public).
    (txt "ts" "tailnet")
    (txt "_dmarc" "v=DMARC1; p=quarantine")
  ]
  # iCloud mail, set up with a one-hour TTL instead of Cloudflare's "auto".
  ++ map (r: r // { ttl = 3600; }) [
    {
      type = "MX";
      name = "@";
      value = "mx01.mail.icloud.com.";
      priority = 10;
    }
    {
      type = "MX";
      name = "@";
      value = "mx02.mail.icloud.com.";
      priority = 10;
    }
    (txt "@" "v=spf1 include:icloud.com ~all")
    (txt "@" "apple-domain=OvjD4lW5ua5mFOUQ")
    (cname "sig1._domainkey" "sig1.dkim.${zone}.at.icloudmailadmin.com." false)
  ];

  records = declared ++ served;

  tokenPath =
    config.flake.darwinConfigurations.io.config.age.secrets.dnscontrol-cloudflare-token.path;
in
{
  flake.modules.darwin.io.age.secrets.dnscontrol-cloudflare-token = {
    rekeyFile = inputs.secrets + "/dnscontrol-cloudflare-token.age";
    owner = "max";
    mode = "0400";
  };

  perSystem =
    { pkgs, ... }:
    let
      dnsconfig =
        pkgs.writeText "dnsconfig.js"
          #js
          ''
            var records = ${builtins.toJSON records};
            var proxy = function (r) { return r.proxied ? CF_PROXY_ON : CF_PROXY_OFF; };
            // TTL 1 is Cloudflare's "auto".
            var ttl = function (r) { return TTL(r.ttl || 1); };
            D("${zone}", NewRegistrar("none"), DnsProvider(NewDnsProvider("cloudflare")),
              DefaultTTL(1),
              records.map(function (r) {
                switch (r.type) {
                  case "A": return A(r.name, r.value, proxy(r), ttl(r));
                  case "AAAA": return AAAA(r.name, r.value, proxy(r), ttl(r));
                  case "CNAME": return CNAME(r.name, r.value, proxy(r), ttl(r));
                  case "MX": return MX(r.name, r.priority, r.value, ttl(r));
                  case "TXT": return TXT(r.name, r.value, ttl(r));
                }
                throw "unsupported record type " + r.type;
              })
            );
          '';
      # The token is substituted from the environment at run time.
      creds = pkgs.writeText "creds.json" (
        builtins.toJSON {
          cloudflare = {
            TYPE = "CLOUDFLAREAPI";
            apitoken = "$CLOUDFLARE_API_TOKEN";
          };
        }
      );
      dns = pkgs.writeShellApplication {
        name = "dns";
        runtimeInputs = [ pkgs.dnscontrol ];
        text = ''
          if [[ $# -eq 0 ]]; then
            echo "usage: dns preview|push|check [dnscontrol flags]" >&2
            exit 1
          fi
          cmd=$1
          shift
          # check validates offline; everything else talks to Cloudflare.
          if [[ $cmd == check ]]; then
            exec dnscontrol check --config ${dnsconfig} "$@"
          fi
          CLOUDFLARE_API_TOKEN=$(< ${tokenPath})
          export CLOUDFLARE_API_TOKEN
          exec dnscontrol "$cmd" --config ${dnsconfig} --creds ${creds} "$@"
        '';
      };
    in
    {
      packages.dns = dns;
      checks.dns = pkgs.runCommand "dnsconfig-check" { nativeBuildInputs = [ pkgs.dnscontrol ]; } ''
        dnscontrol check --config ${dnsconfig}
        touch $out
      '';
    };
}
