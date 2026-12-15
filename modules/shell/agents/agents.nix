{ inputs, ... }:
{
  flake.modules.homeManager.agents =
    {
      pkgs,
      ...
    }:
    {
      imports = with inputs.self.modules.homeManager; [
        agent-skills
        pi
      ];

      home = {
        packages = [
          # For PDF analysis
          pkgs.poppler-utils
        ]
        ++ (
          let
            llm-pkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
          in
          [
            llm-pkgs.claude-code
            (pkgs.symlinkJoin {
              name = "codex-${llm-pkgs.codex.version}";
              paths = [ llm-pkgs.codex ];
              nativeBuildInputs = [ pkgs.makeWrapper ];
              postBuild = ''
                # Codex 0.166.0 does not recognize Rex's Kitty graphics support.
                wrapProgram "$out/bin/codex" \
                  --run 'if [ "''${TERM_PROGRAM-}" = rex ]; then export TERM_PROGRAM=ghostty; fi'
              '';
              inherit (llm-pkgs.codex) meta;
            })
          ]
        );

        persistence."/state".directories = [
          ".claude"
          ".codex"
        ];
        persistence."/state".files = [
          ".claude.json"
        ];
      };
    };
}
