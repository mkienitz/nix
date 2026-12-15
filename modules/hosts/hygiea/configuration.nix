{ inputs, ... }:
{
  flake.modules.nixos.hygiea = {
    imports = with inputs.self.modules.nixos; [
      # base
      system-base
      secrets
      # services
      nginx-base
      coffee-labeler
    ];
    system.stateVersion = "23.11";
  };
}
