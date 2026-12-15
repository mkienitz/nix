{ inputs, ... }:
{
  flake.modules.nixos.iapetus = { pkgs, ... }: {
    imports = with inputs.self.modules.nixos; [
      # Basic
      system-base
      secrets
      impermanence
      # Services
      nginx-base
      restic
      paperless
      bookorbit
      coffee-vault
      home-assistant
      # searxng
      # User
      max-server
    ];
    environment.systemPackages = [ pkgs.wakeonlan ];
  };
}
