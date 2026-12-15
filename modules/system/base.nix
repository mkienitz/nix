{ config, inputs, ... }:
let
  inherit (config) constants;
in
{
  flake.modules.nixos.system-base =
    { pkgs, ... }:
    {
      imports = [
        inputs.self.modules.generic.system-base
      ];
      environment.systemPackages = [
        pkgs.vim
        pkgs.nvd
      ];

      programs.git = {
        enable = true;
        config = {
          safe.directory = "*";
        };
      };

      services.openssh = {
        enable = true;
        settings = {
          PasswordAuthentication = false;
          KbdInteractiveAuthentication = false;
          PermitRootLogin = "yes";
        };
        hostKeys = [
          {
            path = "/etc/ssh/ssh_host_ed25519_key";
            type = "ed25519";
          }
        ];
      };

      security.sudo.enable = false;
      time.timeZone = "Europe/Berlin";

      networking = {
        # To future potential docker user: WARY
        nftables.enable = true;
        firewall.enable = true;
      };

      # Encrypted DNS: systemd-resolved talks DNS-over-TLS to public resolvers
      # only, never to the resolvers DHCP hands out. "#name" is the TLS name
      # each certificate is checked against. Tailscale turns DoT off on its
      # own link, so MagicDNS names still resolve through 100.100.100.100.
      services.resolved = {
        enable = true;
        settings.Resolve = {
          DNS = [
            "1.1.1.1#cloudflare-dns.com"
            "1.0.0.1#cloudflare-dns.com"
            "2606:4700:4700::1111#cloudflare-dns.com"
            "9.9.9.9#dns.quad9.net"
            "149.112.112.112#dns.quad9.net"
            "2620:fe::fe#dns.quad9.net"
            "8.8.8.8#dns.google"
            "8.8.4.4#dns.google"
            "2001:4860:4860::8888#dns.google"
          ];
          # Strict: no fallback to plaintext if TLS fails.
          DNSOverTLS = true;
          # Route every name to the servers above, not to the DHCP ones.
          Domains = [ "~." ];
          # No built-in fallback servers; there is nothing to fall back to.
          FallbackDNS = [ ];
          # Leave the local network to Avahi (Home Assistant).
          LLMNR = false;
          MulticastDNS = false;
        };
      };

      users = {
        mutableUsers = false;
        users.root = {
          shell = pkgs.zsh;
          hashedPassword = "$y$j9T$kkv/hMvXX8zbPnlYpboNC.$/5RpeHyIbZGjKlbl1NFz9Iah01v.95xLLgGpOITX12B";
          openssh.authorizedKeys.keys = constants.sshKeys.yubikeys ++ [ constants.sshKeys.ioRoot ];
        };
      };
    };

  flake.modules.darwin.system-base =
    { lib, pkgs, ... }:
    {
      imports = [
        inputs.self.modules.generic.system-base
      ];

      # Encrypted DNS: a configuration profile makes the system resolver use
      # Cloudflare over DNS-over-HTTPS. macOS will not install profiles without
      # MDM, so this only provides the file: open it once and approve it under
      # System Settings > General > Device Management. Install it again after
      # changing it; the fixed identifiers make the new one replace the old.
      # The profile overrides /etc/resolver files, so the tailnet's names and
      # reverse zones (100.64.0.0/10, fd7a:115c:a1e0::/48) are excluded below;
      # those fall back to the system resolver, which routes them to tailscaled.
      environment.etc."encrypted-dns/cloudflare.mobileconfig".source =
        pkgs.writeText "cloudflare.mobileconfig"
          (
            lib.generators.toPlist { escape = true; } {
              PayloadType = "Configuration";
              PayloadVersion = 1;
              PayloadScope = "System";
              PayloadIdentifier = "com.maxkienitz.encrypted-dns";
              PayloadUUID = "431E9174-7F1D-43F4-9F5D-CF138A3D1890";
              PayloadDisplayName = "Encrypted DNS (Cloudflare)";
              PayloadDescription = "Resolves names through Cloudflare over DNS-over-HTTPS.";
              PayloadContent = [
                {
                  PayloadType = "com.apple.dnsSettings.managed";
                  PayloadVersion = 1;
                  PayloadIdentifier = "com.maxkienitz.encrypted-dns.cloudflare";
                  PayloadUUID = "37B004FE-3089-45CB-9BF3-F4D9C1D070FF";
                  PayloadDisplayName = "Cloudflare DNS-over-HTTPS";
                  DNSSettings = {
                    DNSProtocol = "HTTPS";
                    ServerURL = "https://cloudflare-dns.com/dns-query";
                    # Reaches the server without a plaintext lookup of its name.
                    ServerAddresses = [
                      "1.1.1.1"
                      "1.0.0.1"
                      "2606:4700:4700::1111"
                      "2606:4700:4700::1001"
                    ];
                  };
                  OnDemandRules = [
                    {
                      Action = "EvaluateConnection";
                      ActionParameters = [
                        {
                          DomainAction = "NeverConnect";
                          Domains = [
                            constants.tailnet.domain
                            "0.e.1.a.c.5.1.1.a.7.d.f.ip6.arpa"
                          ]
                          ++ map (n: "${toString n}.100.in-addr.arpa") (lib.range 64 127);
                        }
                      ];
                    }
                    { Action = "Connect"; }
                  ];
                }
              ];
            }
          );
    };

  flake.modules.generic.system-base = {
    programs.zsh = {
      enable = true;
      enableCompletion = false;
    };
    nixpkgs.config.allowUnfree = true;
    nix = {
      optimise.automatic = true;
      gc = {
        automatic = true;
        options = "--delete-older-than 14d";
      };
      registry.p.flake = inputs.nixpkgs;
      registry.t.flake = inputs.nix-templates;
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];
        # Let remote builders fetch inputs from caches instead of receiving them over SSH.
        builders-use-substitutes = true;
        extra-substituters = [
          "https://cache.numtide.com"
        ];
        extra-trusted-public-keys = [
          "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        ];
      };
    };
  };
}
