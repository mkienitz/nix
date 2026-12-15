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

      users = {
        mutableUsers = false;
        users.root = {
          shell = pkgs.zsh;
          hashedPassword = "$y$j9T$kkv/hMvXX8zbPnlYpboNC.$/5RpeHyIbZGjKlbl1NFz9Iah01v.95xLLgGpOITX12B";
          openssh.authorizedKeys.keys = constants.sshKeys.yubikeys ++ [ constants.sshKeys.ioRoot ];
        };
      };

      system.stateVersion = "23.11";
    };

  flake.modules.darwin.system-base = {
    imports = [
      inputs.self.modules.generic.system-base
    ];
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
