{ inputs, ... }:
{
  flake.modules.homeManager.claude =
    { pkgs, ... }:
    {
      home = {
        packages = [
          inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
        ];

        persistence."/state".directories = [
          ".claude"
        ];
        persistence."/state".files = [
          ".claude.json"
        ];
      };
    };
}
