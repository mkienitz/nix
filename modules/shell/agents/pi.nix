{ inputs, ... }:
{
  flake.modules.homeManager.pi =
    {
      pkgs,
      ...
    }:
    {
      programs.pi-coding-agent = {
        enable = true;
        package = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.pi;
        extraPackages = [ pkgs.nodejs ];
        settings.packages = [
          "npm:pi-web-access"
          "npm:@juicesharp/rpiv-ask-user-question"
        ];
      };

      home.persistence."/state".directories = [
        ".pi"
      ];
    };
}
