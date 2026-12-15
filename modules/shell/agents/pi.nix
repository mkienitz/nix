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
        # Shared global instructions, written to ~/.pi/agent/AGENTS.md.
        context = ./AGENTS.md;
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
