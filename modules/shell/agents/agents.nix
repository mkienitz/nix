{ inputs, ... }:
{
  # Coding agents, each in its own module, sharing the skills from
  # agent-skills.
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
