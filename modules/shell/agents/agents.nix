{ inputs, ... }:
{
  # Coding agents. Each one lives in its own module; they share the global
  # instructions in ./AGENTS.md and the skills from agent-skills.
  flake.modules.homeManager.agents =
    { pkgs, ... }:
    {
      imports = with inputs.self.modules.homeManager; [
        agent-skills
        claude
        codex
        pi
      ];

      home.packages = [
        # For PDF analysis
        pkgs.poppler-utils
      ];
    };
}
