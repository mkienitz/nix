{ inputs, ... }:
{
  flake.modules.homeManager.claude =
    { pkgs, ... }:
    {
      home = {
        packages = [
          inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
        ];

        # The shared global instructions; Claude Code only reads CLAUDE.md.
        file.".claude/CLAUDE.md".source = ./AGENTS.md;

        persistence."/state".directories = [
          ".claude"
        ];
        persistence."/state".files = [
          ".claude.json"
        ];
      };
    };
}
