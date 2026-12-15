{ inputs, ... }:
{
  flake.modules.nixos.gonggong = {
    imports = with inputs.self.modules.nixos; [
      # base
      system-base
      secrets
      # services
      nginx-cloudflare
      bipper
      redirects
      portfolio
      authelia
    ];
    system.stateVersion = "23.11";
  };
}
