{ inputs, ... }:
{
  flake.modules.homeManager.codex =
    { pkgs, ... }:
    let
      codex = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex;
    in
    {
      home = {
        packages = [
          (pkgs.symlinkJoin {
            name = "codex-${codex.version}";
            paths = [ codex ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              # Codex 0.166.0 does not recognize Rex's Kitty graphics support.
              wrapProgram "$out/bin/codex" \
                --run 'if [ "''${TERM_PROGRAM-}" = rex ]; then export TERM_PROGRAM=ghostty; fi'
            '';
            inherit (codex) meta;
          })
        ];

        # The shared global instructions.
        file.".codex/AGENTS.md".source = ./AGENTS.md;

        persistence."/state".directories = [
          ".codex"
        ];
      };
    };
}
