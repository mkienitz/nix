{
  # Agent Skills shared by every coding agent. Codex and Pi read
  # ~/.agents/skills (the Agent Skills standard); Claude Code reads only
  # ~/.claude/skills, so each skill gets a link there pointing at its
  # ~/.agents/skills entry. Only the named skills are managed: skills that tools
  # install themselves (e.g. Rex) and Claude's synced/ folder are left alone.
  #
  # Add a skill by creating _skills/<name>/SKILL.md next to this file (the
  # underscore keeps import-tree out of it), or set agents.skills.<name>.
  flake.modules.homeManager.agent-skills =
    { config, lib, ... }:
    let
      skillsDir = ./_skills;
      bundled = lib.optionalAttrs (builtins.pathExists skillsDir) (
        lib.mapAttrs (name: _: skillsDir + "/${name}") (
          lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsDir)
        )
      );
      agentsSkills = "${config.home.homeDirectory}/.agents/skills";
      # Claude Code won't load skills with these names outside a plugin.
      reserved = [
        "synced"
        "anthropic-skills"
      ];
    in
    {
      options.agents.skills = lib.mkOption {
        type = lib.types.attrsOf lib.types.path;
        default = { };
        description = "Skill directories (each containing SKILL.md), keyed by skill name.";
      };

      config = {
        agents.skills = bundled;

        assertions = map (name: {
          assertion = !(config.agents.skills ? ${name});
          message = "agents.skills: '${name}' is a reserved skill name in Claude Code.";
        }) reserved;

        home.file = lib.concatMapAttrs (name: source: {
          ".agents/skills/${name}".source = source;
          ".claude/skills/${name}".source = config.lib.file.mkOutOfStoreSymlink "${agentsSkills}/${name}";
        }) config.agents.skills;

        # Also keeps skills that tools install themselves into ~/.agents/skills.
        home.persistence."/state".directories = [ ".agents" ];
      };
    };
}
